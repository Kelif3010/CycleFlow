import Foundation
import Testing
@testable import CycleFlow

@Suite("Sheet Action Flow")
struct SheetActionFlowTests {
    @MainActor
    @Test("runs success feedback only after the action completes")
    func runsSuccessFeedbackOnlyAfterTheActionCompletes() async {
        var events: [String] = []

        await SheetActionPerformer.run(
            action: {
                events.append("action-start")
                await Task.yield()
                events.append("action-finish")
            },
            onSuccess: {
                events.append("success")
            },
            onFailure: { _ in
                events.append("failure")
            }
        )

        #expect(events == ["action-start", "action-finish", "success"])
    }

    @MainActor
    @Test("surfaces the thrown error message instead of success feedback")
    func surfacesTheThrownErrorMessageInsteadOfSuccessFeedback() async {
        struct SampleError: LocalizedError {
            var errorDescription: String? { "Persist failed" }
        }

        var events: [String] = []
        var failureMessage: String?

        await SheetActionPerformer.run(
            action: {
                throw SampleError()
            },
            onSuccess: {
                events.append("success")
            },
            onFailure: { message in
                events.append("failure")
                failureMessage = message
            }
        )

        #expect(events == ["failure"])
        #expect(failureMessage == "Persist failed")
    }
}
