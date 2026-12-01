import Foundation
import XCTest

final class PlaySlotScreenshots: XCTestCase {
    private struct DemoLogin: Decodable {
        let email: String
        let password: String
    }

    @MainActor
    func testCaptureScreens() throws {
        continueAfterFailure = false
        let fixture = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "DemoLogin", withExtension: "json"))
        let login = try JSONDecoder().decode(DemoLogin.self, from: Data(contentsOf: fixture))
        let app = XCUIApplication()
        app.launch()

        let email = app.textFields["login-email"]
        XCTAssertTrue(email.waitForExistence(timeout: 30))
        capture("01-sign-in")

        app.buttons["New to PlaySlot? Register"].tap()
        XCTAssertTrue(app.textFields["Full name"].waitForExistence(timeout: 8))
        capture("02-register")
        app.buttons["Already registered? Sign in"].tap()

        email.tap()
        email.typeText(login.email)
        let password = app.secureTextFields["login-password"]
        password.tap()
        password.typeText(login.password)
        let signIn = app.buttons["login-submit"]
        if !signIn.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(signIn.isEnabled)
        signIn.tap()

        let explore = app.navigationBars["Explore"]
        XCTAssertTrue(explore.waitForExistence(timeout: 45))
        let ground = app.descendants(matching: .any).matching(identifier: "ground-demo-basketball").firstMatch
        XCTAssertTrue(ground.waitForExistence(timeout: 30))
        capture("03-explore")

        if !ground.isHittable {
            app.swipeUp()
        }
        ground.tap()
        XCTAssertTrue(app.navigationBars["Book a ground"].waitForExistence(timeout: 20))
        app.buttons["Tomorrow"].tap()
        let available = app.buttons.matching(identifier: "slot-available").firstMatch
        XCTAssertTrue(available.waitForExistence(timeout: 25))
        if !available.isHittable { app.swipeUp() }
        capture("04-ground-and-slots")

        available.tap()
        let confirm = app.buttons["Confirm booking"]
        XCTAssertTrue(confirm.isEnabled)
        capture("07-selected-slot")

        app.tabBars.buttons["Bookings"].tap()
        XCTAssertTrue(app.navigationBars["My bookings"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.staticTexts["Confirmed"].waitForExistence(timeout: 25))
        capture("05-bookings")

        app.buttons["Cancel booking"].tap()
        let keepBooking = app.buttons["Keep booking"]
        XCTAssertTrue(keepBooking.waitForExistence(timeout: 8))
        capture("08-cancel-confirmation")
        keepBooking.tap()

        app.tabBars.buttons["Profile"].tap()
        XCTAssertTrue(app.navigationBars["Profile"].waitForExistence(timeout: 15))
        capture("06-profile")

        app.buttons["Sign out"].tap()
        XCTAssertTrue(app.buttons["Stay signed in"].waitForExistence(timeout: 8))
        capture("09-sign-out-confirmation")
    }

    private func capture(_ name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(data: screenshot.pngRepresentation, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
