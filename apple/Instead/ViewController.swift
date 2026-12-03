//
//  ViewController.swift
//  Instead
//

import UIKit
import WebKit

// The app only exists to carry the Safari extension, so it shows one page
// saying how to turn it on.
class ViewController: UIViewController {

    @IBOutlet var webView: WKWebView!

    override func viewDidLoad() {
        super.viewDidLoad()
        webView.scrollView.isScrollEnabled = false
        webView.loadFileURL(Bundle.main.url(forResource: "Main", withExtension: "html")!, allowingReadAccessTo: Bundle.main.resourceURL!)
    }

}
