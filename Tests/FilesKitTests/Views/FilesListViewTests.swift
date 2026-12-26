// SPDX-License-Identifier: MIT

import Testing

@testable import FilesKit

@Suite("FilesListView")
@MainActor
struct FilesListViewTests {
    @Test func aFileShowsItsOwnSize() {
        let row = TestModel.row("a.jar", size: 2_048)
        #expect(
            FilesListView.sizeText(row, folderSize: nil, language: "en") == FilesListView.bytes(2_048, language: "en"))
    }

    @Test func aFolderWaitsForItsMeasurement() {
        #expect(FilesListView.sizeText(TestModel.row("world", directory: true), folderSize: nil, language: "en") == "…")
    }

    @Test func aMeasuredFolderShowsItsTotal() {
        let size = FolderSize(bytes: 10_000_000, complete: true)
        #expect(
            FilesListView.sizeText(TestModel.row("world", directory: true), folderSize: size, language: "en")
                == FilesListView.bytes(10_000_000, language: "en"))
    }

    @Test func aWalkThatStoppedEarlySaysThereIsMore() {
        let size = FolderSize(bytes: 10_000_000, complete: false)
        #expect(
            FilesListView.sizeText(TestModel.row("world", directory: true), folderSize: size, language: "en")
                == FilesListView.bytes(10_000_000, language: "en") + "+")
    }

    @Test func byteCountsReadAsFileSizes() {
        // macOS writes 0 bytes as "Zero kB".
        #expect(!FilesListView.bytes(0, language: "en").isEmpty)
        #expect(FilesListView.bytes(1_500_000, language: "en").contains("1.5"))
        #expect(FilesListView.bytes(1_500_000, language: "en") != FilesListView.bytes(1_500, language: "en"))
    }

    @Test func theActivityPopoverFollowsItsRow() {
        let model = TestModel.over(ListingOnlyProvider())
        let shown = model.isShowingActivity(on: "a.txt")
        #expect(!shown.wrappedValue)
        model.activity = FileActivity(anchor: .row("a.txt"), message: "m", state: .running)
        #expect(shown.wrappedValue)
        #expect(!model.isShowingActivity(on: "b.txt").wrappedValue)
    }

    @Test func dismissingAFinishedActivityClearsIt() {
        let model = TestModel.over(ListingOnlyProvider())
        model.activity = FileActivity(anchor: .row("a.txt"), message: "m", state: .done)
        model.isShowingActivity(on: "a.txt").wrappedValue = false
        #expect(model.activity == nil)
    }

    @Test func aRunningActivityStaysWhenDismissed() {
        let model = TestModel.over(ListingOnlyProvider())
        model.activity = FileActivity(anchor: .row("a.txt"), message: "m", state: .running)
        model.isShowingActivity(on: "a.txt").wrappedValue = false
        #expect(model.activity != nil)
    }
}
