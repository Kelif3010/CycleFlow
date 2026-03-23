//
//  CycleFlow2_0UITestsLaunchTests.swift
//  CycleFlow2.0UITests
//
//  Created by Ken  on 3/17/26.
//

import XCTest

final class CycleFlow2_0UITestsLaunchTests: XCTestCase {

    override class var runsForEachTargetApplicationUIConfiguration: Bool {
        true
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testLaunch() throws {
        let app = XCUIApplication()
        app.launchEnvironment["CYCLEFLOW_SIMULATOR_SEED"] = "1"
        app.launchEnvironment["CYCLEFLOW_SIMULATOR_RESET"] = "1"
        app.launchArguments += ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Launch Screen"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
