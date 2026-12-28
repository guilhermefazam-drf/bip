import Testing

@testable import DrIslandCore

@Suite struct LinkedTaskDetailTests {
    @Test func aReadTaskLosesItsKeyBeforeItsStatus() {
        #expect(LinkedTaskDetail.steps(hasStatus: true) == [.full, .status, .icon])
    }

    /// Without a status, leaving the key out already leaves the icon alone.
    @Test func anUnreadTaskHasNoStatusStep() {
        #expect(LinkedTaskDetail.steps(hasStatus: false) == [.full, .icon])
    }

    @Test func eachStepShowsLessThanTheOneBefore() {
        #expect(LinkedTaskDetail.full.showsKey && LinkedTaskDetail.full.showsStatus)
        #expect(!LinkedTaskDetail.status.showsKey && LinkedTaskDetail.status.showsStatus)
        #expect(!LinkedTaskDetail.icon.showsKey && !LinkedTaskDetail.icon.showsStatus)
    }
}
