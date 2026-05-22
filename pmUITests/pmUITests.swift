import CoreGraphics
import XCTest

final class pmUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testStartGameFromMenu() throws {
        let app = XCUIApplication()
        app.launchArguments = ["UITestAutoStartGame"]
        app.launch()

        let gameView = app.otherElements["gameSceneView"]
        XCTAssertTrue(gameView.waitForExistence(timeout: 4))
        XCTAssertEqual(gameView.value as? String, "running")
    }

    @MainActor
    func testGameOverMenuAndRestartFlows() throws {
        let app = XCUIApplication()
        app.launchArguments = ["UITestStartInGame", "UITestShowGameOver", "UITestAutoReturnToMenu"]
        app.launch()

        XCTAssertTrue(app.otherElements["menuSceneView"].waitForExistence(timeout: 4))

        app.terminate()

        let restartApp = XCUIApplication()
        restartApp.launchArguments = ["UITestStartInGame", "UITestShowGameOver", "UITestAutoRestartFromGameOver"]
        restartApp.launch()

        let restartGameView = restartApp.otherElements["gameSceneView"]
        XCTAssertTrue(restartGameView.waitForExistence(timeout: 4))
        XCTAssertEqual(restartGameView.value as? String, "running")
    }

    @MainActor
    func testLaunchPerformance() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.otherElements["menuSceneView"].waitForExistence(timeout: 2))
    }
}
