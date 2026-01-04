//
//  HideStatisticsManagerTests.swift
//  TTDockTests
//
//  Created by TTDock on 2025/01/04.
//  隐藏统计功能 - 单元测试
//

@testable import TTDock
import XCTest

final class HideStatisticsManagerTests: XCTestCase {
    var sut: HideStatisticsManager!

    override func setUp() {
        super.setUp()
        let testDefaults = UserDefaults(suiteName: "TTDockStatisticsTests")!
        testDefaults.removePersistentDomain(forName: "TTDockStatisticsTests")
        sut = HideStatisticsManager(userDefaults: testDefaults)
    }

    override func tearDown() {
        sut.clearAllRecords()
        sut = nil
        super.tearDown()
    }

    // MARK: - 测试: 记录隐藏

    func test_recordHide_shouldSaveRecord() {
        // Given
        let bundleId = "com.test.app"
        let appName = "Test App"

        // When
        sut.recordHide(bundleId: bundleId, appName: appName)

        // Then
        let records = sut.getAllRecords()
        XCTAssertEqual(records.count, 1, "应该有一条记录")
        XCTAssertEqual(records.first?.bundleId, bundleId, "bundleId 应匹配")
        XCTAssertEqual(records.first?.appName, appName, "appName 应匹配")
    }

    func test_recordHide_multipleTimes_shouldSaveAllRecords() {
        // When
        sut.recordHide(bundleId: "com.app1", appName: "App 1")
        sut.recordHide(bundleId: "com.app2", appName: "App 2")
        sut.recordHide(bundleId: "com.app1", appName: "App 1")

        // Then
        let records = sut.getAllRecords()
        XCTAssertEqual(records.count, 3, "应该有三条记录")
    }

    // MARK: - 测试: 按日期获取统计

    func test_getTodayStats_shouldReturnCorrectCount() {
        // Given
        sut.recordHide(bundleId: "com.app1", appName: "App 1")
        sut.recordHide(bundleId: "com.app1", appName: "App 1")
        sut.recordHide(bundleId: "com.app2", appName: "App 2")

        // When
        let stats = sut.getTodayStats()

        // Then
        XCTAssertEqual(stats.count, 2, "应该有两个应用的统计")

        let app1Stats = stats.first { $0.bundleId == "com.app1" }
        XCTAssertEqual(app1Stats?.count, 2, "App 1 应该有 2 次")

        let app2Stats = stats.first { $0.bundleId == "com.app2" }
        XCTAssertEqual(app2Stats?.count, 1, "App 2 应该有 1 次")
    }

    func test_getTodayTotalCount_shouldReturnSum() {
        // Given
        sut.recordHide(bundleId: "com.app1", appName: "App 1")
        sut.recordHide(bundleId: "com.app1", appName: "App 1")
        sut.recordHide(bundleId: "com.app2", appName: "App 2")

        // When
        let total = sut.getTodayTotalCount()

        // Then
        XCTAssertEqual(total, 3, "总次数应为 3")
    }

    // MARK: - 测试: 清除记录

    func test_clearAllRecords_shouldRemoveAllData() {
        // Given
        sut.recordHide(bundleId: "com.app1", appName: "App 1")
        sut.recordHide(bundleId: "com.app2", appName: "App 2")
        XCTAssertEqual(sut.getAllRecords().count, 2, "应有记录")

        // When
        sut.clearAllRecords()

        // Then
        XCTAssertEqual(sut.getAllRecords().count, 0, "记录应被清除")
        XCTAssertEqual(sut.getTodayTotalCount(), 0, "总数应为 0")
    }

    // MARK: - 测试: 数据持久化

    func test_records_shouldPersistAcrossInstances() {
        // Given
        let testDefaults = UserDefaults(suiteName: "TTDockPersistTest")!
        testDefaults.removePersistentDomain(forName: "TTDockPersistTest")

        let manager1 = HideStatisticsManager(userDefaults: testDefaults)
        manager1.recordHide(bundleId: "com.test", appName: "Test")

        // When
        let manager2 = HideStatisticsManager(userDefaults: testDefaults)

        // Then
        XCTAssertEqual(manager2.getAllRecords().count, 1, "记录应在实例间持久化")

        // Cleanup
        manager2.clearAllRecords()
    }

    // MARK: - 测试: HideRecord 结构

    func test_hideRecord_dateString_shouldFormatCorrectly() {
        // Given
        let record = HideRecord(bundleId: "com.test", appName: "Test", timestamp: Date())

        // Then
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let expected = formatter.string(from: Date())

        XCTAssertEqual(record.dateString, expected, "日期字符串格式应正确")
    }

    func test_hideRecord_coding_shouldEncodeAndDecode() throws {
        // Given
        let original = HideRecord(bundleId: "com.test", appName: "Test App", timestamp: Date())

        // When
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(HideRecord.self, from: data)

        // Then
        XCTAssertEqual(decoded.bundleId, original.bundleId)
        XCTAssertEqual(decoded.appName, original.appName)
    }

    // MARK: - 测试: 统计排序

    func test_getTodayStats_shouldSortByCountDescending() {
        // Given
        sut.recordHide(bundleId: "com.low", appName: "Low")
        sut.recordHide(bundleId: "com.high", appName: "High")
        sut.recordHide(bundleId: "com.high", appName: "High")
        sut.recordHide(bundleId: "com.high", appName: "High")
        sut.recordHide(bundleId: "com.mid", appName: "Mid")
        sut.recordHide(bundleId: "com.mid", appName: "Mid")

        // When
        let stats = sut.getTodayStats()

        // Then
        XCTAssertEqual(stats[0].bundleId, "com.high", "第一名应是 High")
        XCTAssertEqual(stats[0].count, 3)
        XCTAssertEqual(stats[1].bundleId, "com.mid", "第二名应是 Mid")
        XCTAssertEqual(stats[1].count, 2)
        XCTAssertEqual(stats[2].bundleId, "com.low", "第三名应是 Low")
        XCTAssertEqual(stats[2].count, 1)
    }
}
