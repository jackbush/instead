// Takes the App Store screenshots in store/apple/ from store/apple/screenshots.json,
// which is the JSON that /design/screenshots copies out. Its Render button does
// the same. Needs a Mac with Xcode and ffmpeg.
//
//   npm run screenshots [-- new.json]
//
// New JSON replaces screenshots.json once its screenshots are taken.
//
// The iPhone and iPad ones are a debug build in two simulators kept for this,
// which it makes the first time. The Mac app opens on this Mac for a few seconds
// a shot, and its window goes on a gradient. Stage.swift is the app's side.
import { execFile, spawn } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { homedir, tmpdir } from "node:os";
import { join } from "node:path";
import { createInterface } from "node:readline";
import { setTimeout as sleep } from "node:timers/promises";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";
import { colour, values, darkValues } from "./brand.mjs";
import { DEVICES, arcOf, cleanShots, fileName } from "../website/design/shots.js";

const exec = promisify(execFile);
const run = (command, args, options) => exec(command, args, { maxBuffer: 2 ** 26, ...options });
const simctl = (...args) => run("xcrun", ["simctl", ...args]);
const ROOT = fileURLToPath(new URL("..", import.meta.url));
export const FOLDER = join(ROOT, "store/apple");
export const SAVED = join(FOLDER, "screenshots.json");
// Kept between runs, so only the first build is slow.
const BUILD = join(homedir(), "Library/Caches/instead-screenshots");
const APP = "io.github.jackbush.instead";

async function build(destination, ...settings) {
  try {
    await run("xcodebuild", ["build", "-quiet", "-project", join(ROOT, "apple/Instead.xcodeproj"), "-scheme", "Instead", "-configuration", "Debug",
      "-destination", destination, "-derivedDataPath", BUILD, "ARCHS=arm64", ...settings]);
  } catch (error) {
    const lines = `${error.stdout}${error.stderr}`.split("\n").filter((line) => line.includes("error:"));
    throw new Error(`The app didn’t build. ${lines[0] ?? error.message}`);
  }
}

const stage = ({ curve, ...shot }) => JSON.stringify({ ...shot, arc: arcOf(curve) });

// Takes pictures until two in a row are the same, so nothing is still moving.
async function settled(take) {
  let last;
  for (let i = 0; i < 20; i++) {
    const image = await take();
    if (last?.equals(image)) return image;
    last = image;
    await sleep(500);
  }
  throw new Error("The screen never stopped changing.");
}

// Opens the app, waits for it to say its scene is up, and takes its picture.
// `take` gets the number of its window on the Mac.
async function onStage(command, args, env, take) {
  const app = spawn(command, args, { env: { ...process.env, ...env }, stdio: ["ignore", "pipe", "ignore"] });
  const giveUp = setTimeout(() => app.kill(), 40_000);
  try {
    for await (const line of createInterface({ input: app.stdout })) {
      const up = line.match(/^staged ?(\d*)$/);
      if (!up) continue;
      await sleep(1500);
      return await settled(() => take(up[1]));
    }
    throw new Error("The app closed before its scene was up.");
  } finally {
    clearTimeout(giveUp);
    app.kill();
  }
}

async function simulate(device, shots, out, report) {
  const { label, simulator, width, height } = DEVICES[device];
  const name = `Instead screenshots ${device}`;
  const { devices } = JSON.parse((await simctl("list", "devices", "available", "-j")).stdout);
  const id = Object.values(devices).flat().find((d) => d.name === name)?.udid ?? (await simctl("create", name, simulator)).stdout.trim();
  report(`${label}: starting the simulator`);
  await simctl("bootstatus", id, "-b");
  try {
    await simctl("status_bar", id, "override", "--time", "09:41", "--batteryState", "discharging", "--batteryLevel", "100", "--wifiBars", "3", "--cellularBars", "4");
    await simctl("install", id, join(BUILD, "Build/Products/Debug-iphonesimulator/Instead.app"));
    for (const [i, shot] of shots.entries()) {
      report(`${label}: ${i + 1} of ${shots.length}`);
      const raw = join(out, `${device}.raw.png`);
      const file = join(out, fileName(device, i, shot));
      await onStage("xcrun", ["simctl", "launch", "--console-pty", "--terminate-running-process", id, APP], { SIMCTL_CHILD_INSTEAD_STAGE: stage(shot) }, async () => {
        await simctl("io", id, "screenshot", raw);
        return readFileSync(raw);
      });
      await toSrgb(raw);
      // The simulator leaves a few black pixels in the top left corner, so this
      // covers them with the ones beside them.
      await run("ffmpeg", ["-v", "error", "-y", "-i", raw, "-filter_complex", "split[a][b];[b]crop=6:6:6:0[c];[a][c]overlay=0:0:format=rgb,format=rgb24", "-frames:v", "1", file]);
      rmSync(raw);
      await checkSize(file, width, height);
    }
  } finally {
    await simctl("shutdown", id).catch(() => {});
  }
  report(`${label}: done`);
}

async function checkSize(file, width, height) {
  const { stdout } = await run("sips", ["-g", "pixelWidth", "-g", "pixelHeight", file]);
  const size = [...stdout.matchAll(/pixel\w+: (\d+)/g)].map(([, n]) => Number(n)).join(" × ");
  if (size !== `${width} × ${height}`) throw new Error(`A screenshot came out ${size}, and it has to be ${width} × ${height}.`);
}

// The gradient behind the Mac window, from the colours on the other side of
// the wheel so the window stands out.
function backdrop({ hue, dark }, width, height) {
  const c = colour.brandColours({ ...(dark ? darkValues : values), h: (hue + 180) % 360 });
  const stops = colour.gradientSrgb(c.secondary, c.primary);
  const css = (rgb) => `rgb(${rgb.map((x) => Math.round(x * 255)).join(",")})`;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}"><linearGradient id="g" x1="0" y1="0" x2="0.35" y2="1">${
    stops.map((rgb, i) => `<stop offset="${i / (stops.length - 1)}" stop-color="${css(rgb)}"/>`).join("")}</linearGradient><rect width="${width}" height="${height}" fill="url(#g)"/></svg>`;
}

async function onMac(shots, out, report) {
  const { label, width, height } = DEVICES.mac;
  const dir = mkdtempSync(join(tmpdir(), "instead-mac-"));
  try {
    for (const [i, shot] of shots.entries()) {
      report(`${label}: ${i + 1} of ${shots.length}`);
      const window = join(dir, "window.png");
      // The app closes if you click on something else while its window is up.
      for (let tries = 1; ; tries++) {
        try {
          await photographWindow(shot, window);
          break;
        } catch (error) {
          if (tries === 5) throw new Error(`Couldn’t take the Mac’s window. ${error.stderr?.trim() || error.message}`);
        }
      }
      writeFileSync(join(dir, "back.svg"), backdrop(shot, width, height));
      await run("sips", ["-s", "format", "png", join(dir, "back.svg"), "--out", join(dir, "back.png")]);
      const file = join(out, fileName("mac", i, shot));
      await run("ffmpeg", ["-v", "error", "-y", "-i", join(dir, "back.png"), "-i", window, "-filter_complex", "overlay=(W-w)/2:(H-h)/2:format=rgb,format=rgb24", "-frames:v", "1", file]);
      await checkSize(file, width, height);
    }
  } finally {
    rmSync(dir, { recursive: true });
  }
  report(`${label}: done`);
}

async function photographWindow(shot, file) {
  await onStage(join(BUILD, "Build/Products/Debug/Instead.app/Contents/MacOS/Instead"), [], { INSTEAD_STAGE: stage(shot) }, async (number) => {
    await run("screencapture", ["-x", `-l${number}`, file]);
    return readFileSync(file);
  });
  await toSrgb(file);
}

// ffmpeg takes no notice of a screen's colour profile.
const toSrgb = (file) => run("sips", ["--matchTo", "/System/Library/ColorSync/Profiles/sRGB Profile.icc", file]);

let rendering = false;

// Takes every shot on every device, then replaces what's in store/apple/. If
// anything fails, what was there stays.
export async function renderScreenshots(input, report = () => {}) {
  if (rendering) throw new Error("It’s already rendering.");
  rendering = true;
  const out = mkdtempSync(join(tmpdir(), "instead-screenshots-"));
  try {
    const shots = cleanShots(input);
    mkdirSync(BUILD, { recursive: true });
    // One after the other, since both builds write dist/.
    report("Building the iPhone and iPad app");
    await build("generic/platform=iOS Simulator");
    report("Building the Mac app");
    // Unsigned, so it can't reach this Mac's own settings or iCloud.
    await build("generic/platform=macOS", "CODE_SIGNING_ALLOWED=NO");
    const taken = await Promise.allSettled([simulate("iphone", shots, out, report), simulate("ipad", shots, out, report), onMac(shots, out, report)]);
    const failed = taken.find(({ status }) => status === "rejected");
    if (failed) throw failed.reason;
    for (const file of readdirSync(FOLDER)) if (file.endsWith(".png")) rmSync(join(FOLDER, file));
    for (const file of readdirSync(out)) copyFileSync(join(out, file), join(FOLDER, file));
    writeFileSync(SAVED, JSON.stringify({ design: "screenshots", shots }, null, 2) + "\n");
    report("Saved in store/apple");
  } finally {
    rendering = false;
    rmSync(out, { recursive: true, force: true });
  }
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const data = JSON.parse(readFileSync(process.argv[2] ?? SAVED, "utf8"));
  if (data?.design !== "screenshots") throw new Error("This isn’t JSON from /design/screenshots.");
  await renderScreenshots(data.shots, console.log);
}
