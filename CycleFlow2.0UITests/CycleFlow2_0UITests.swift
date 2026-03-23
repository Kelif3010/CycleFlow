//
//  CycleFlow2_0UITests.swift
//  CycleFlow2.0UITests
//
//  Created by Ken  on 3/17/26.
//

import XCTest

final class CycleFlow2_0UITests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    @MainActor
    func testSimulatorSeedShowsCoreProductStates() throws {
        let app = XCUIApplication()
        configureSeededLaunch(for: app)
        app.launch()

        XCTAssertTrue(app.tabBars.buttons["Heute"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Training loggen"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Periode eintragen"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Gewichts-Kontext"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Apple Health"].waitForExistence(timeout: 5))

        app.tabBars.buttons["Insights"].tap()
        XCTAssertTrue(app.staticTexts["Zyklus-Validierung"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Gewichts-Kontext"].waitForExistence(timeout: 5))

        app.tabBars.buttons["Kalender"].tap()
        let powerWindowDay = app.buttons.matching(NSPredicate(format: "value CONTAINS %@", "Power Window")).firstMatch
        XCTAssertTrue(powerWindowDay.waitForExistence(timeout: 5))
    }

    @MainActor
    func testLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            let app = XCUIApplication()
            configureSeededLaunch(for: app)
            app.launch()
        }
    }

    private func configureSeededLaunch(for app: XCUIApplication) {
        app.launchEnvironment["CYCLEFLOW_SIMULATOR_SEED"] = "1"
        app.launchEnvironment["CYCLEFLOW_SIMULATOR_RESET"] = "1"
        app.launchArguments += ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
    }
}
