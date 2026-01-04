//
//  HideStatisticsManager.swift
//  TTDock
//
//  Created by TTDock on 2025/01/04.
//  隐藏统计功能 - 数据管理器
//

import Foundation
import Cocoa

// MARK: - 隐藏记录

/// 单次隐藏操作的记录
struct HideRecord: Codable, Equatable {
    let bundleId: String
    let appName: String
    let timestamp: Date
    
    /// 日期字符串（用于分组）
    var dateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: timestamp)
    }
}

// MARK: - 每日统计

/// 某日某应用的统计数据
struct DailyAppStats: Identifiable {
    let id = UUID()
    let bundleId: String
    let appName: String
    let count: Int
    let appIcon: NSImage?
}

// MARK: - 统计管理器

/// 管理隐藏操作统计数据的类
final class HideStatisticsManager {
    
    // MARK: - 单例
    
    static let shared = HideStatisticsManager()
    
    // MARK: - 常量
    
    private enum Keys {
        static let hideRecords = "TTDock.hideRecords"
    }
    
    // MARK: - 属性
    
    private let userDefaults: UserDefaults
    private var records: [HideRecord] = []
    
    /// 最大保留天数
    private let maxRetentionDays: Int = 30
    
    // MARK: - 初始化
    
    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        loadRecords()
        cleanOldRecords()
    }
    
    // MARK: - 记录操作
    
    /// 记录一次隐藏操作
    func recordHide(bundleId: String, appName: String) {
        let record = HideRecord(
            bundleId: bundleId,
            appName: appName,
            timestamp: Date()
        )
        records.append(record)
        saveRecords()
        print("📊 记录隐藏: \(appName) (\(bundleId))")
    }
    
    // MARK: - 查询 API
    
    /// 获取今天的统计
    func getTodayStats() -> [DailyAppStats] {
        return getStatsForDate(Date())
    }
    
    /// 获取指定日期的统计
    func getStatsForDate(_ date: Date) -> [DailyAppStats] {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let targetDateString = formatter.string(from: date)
        
        // 过滤当天记录
        let dayRecords = records.filter { $0.dateString == targetDateString }
        
        // 按应用分组统计
        var appCounts: [String: (name: String, count: Int)] = [:]
        for record in dayRecords {
            if let existing = appCounts[record.bundleId] {
                appCounts[record.bundleId] = (existing.name, existing.count + 1)
            } else {
                appCounts[record.bundleId] = (record.appName, 1)
            }
        }
        
        // 转换为统计数组，按次数降序排列
        return appCounts.map { bundleId, data in
            DailyAppStats(
                bundleId: bundleId,
                appName: data.name,
                count: data.count,
                appIcon: getAppIcon(bundleId: bundleId)
            )
        }.sorted { $0.count > $1.count }
    }
    
    /// 获取今天的总隐藏次数
    func getTodayTotalCount() -> Int {
        let todayStats = getTodayStats()
        return todayStats.reduce(0) { $0 + $1.count }
    }
    
    /// 获取指定日期的总隐藏次数
    func getTotalCountForDate(_ date: Date) -> Int {
        let stats = getStatsForDate(date)
        return stats.reduce(0) { $0 + $1.count }
    }
    
    /// 获取所有记录（用于测试）
    func getAllRecords() -> [HideRecord] {
        return records
    }
    
    /// 获取有记录的日期列表
    func getRecordedDates() -> [Date] {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        
        let uniqueDateStrings = Set(records.map { $0.dateString })
        return uniqueDateStrings.compactMap { formatter.date(from: $0) }.sorted(by: >)
    }
    
    // MARK: - 数据管理
    
    /// 清除所有记录
    func clearAllRecords() {
        records.removeAll()
        saveRecords()
        print("📊 已清除所有统计记录")
    }
    
    // MARK: - 持久化
    
    private func loadRecords() {
        guard let data = userDefaults.data(forKey: Keys.hideRecords) else {
            records = []
            return
        }
        
        do {
            records = try JSONDecoder().decode([HideRecord].self, from: data)
            print("📊 加载了 \(records.count) 条隐藏记录")
        } catch {
            print("⚠️ 加载隐藏记录失败: \(error)")
            records = []
        }
    }
    
    private func saveRecords() {
        do {
            let data = try JSONEncoder().encode(records)
            userDefaults.set(data, forKey: Keys.hideRecords)
        } catch {
            print("⚠️ 保存隐藏记录失败: \(error)")
        }
    }
    
    /// 清理超过保留期限的旧记录
    private func cleanOldRecords() {
        let cutoffDate = Calendar.current.date(
            byAdding: .day, 
            value: -maxRetentionDays, 
            to: Date()
        ) ?? Date()
        
        let originalCount = records.count
        records = records.filter { $0.timestamp > cutoffDate }
        
        if records.count < originalCount {
            saveRecords()
            print("📊 清理了 \(originalCount - records.count) 条过期记录")
        }
    }
    
    // MARK: - 辅助方法
    
    private func getAppIcon(bundleId: String) -> NSImage? {
        guard let appPath = NSWorkspace.shared.urlForApplication(
            withBundleIdentifier: bundleId
        )?.path else {
            return nil
        }
        return NSWorkspace.shared.icon(forFile: appPath)
    }
}
