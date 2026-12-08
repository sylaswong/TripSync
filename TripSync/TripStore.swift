import Foundation
import SwiftUI
import Observation

@Observable
class TripStore {
    var tripName: String = "京都 3 日游"
    var members: [Member] = []
    var currentMemberID: String = "m1"
    var inspirations: [InspirationItem] = []
    var itinerary: [ItineraryItem] = []
    var expenses: [Expense] = []
    var checklist: [ChecklistItem] = []
    
    private let saveKey = "TripSync_iOS_Data_v1"
    
    var currentMember: Member {
        members.first { $0.id == currentMemberID } ?? members[0]
    }
    
    init() {
        loadData()
    }
    
    // MARK: - 1. 灵感池逻辑
    var sortedInspirations: [InspirationItem] {
        inspirations.sorted { $0.voterIDs.count > $1.voterIDs.count }
    }
    
    func toggleVote(for itemID: UUID) {
        guard let idx = inspirations.firstIndex(where: { $0.id == itemID }) else { return }
        if inspirations[idx].voterIDs.contains(currentMemberID) {
            inspirations[idx].voterIDs.remove(currentMemberID)
        } else {
            inspirations[idx].voterIDs.insert(currentMemberID)
        }
        saveData()
    }
    
    /// 本地智能解析攻略文本（可在此处替换为 Gemini API 网络请求）
    func parseAndAddInspiration(rawText: String) {
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        
        let category: PlaceCategory
        if text.contains("吃") || text.contains("拉面") || text.contains("烤肉") || text.contains("咖啡") || text.contains("餐厅") {
            category = .food
        } else if text.contains("酒店") || text.contains("民宿") || text.contains("住") {
            category = .stay
        } else {
            category = .play
        }
        
        // 提取数字作为人均预算
        let numbers = text.components(separatedBy: CharacterSet.decimalDigits.inverted).compactMap { Int($0) }
        let cost = numbers.first ?? 100
        
        // 截取前14个字作为地点名
        let cleanTitle = String(text.components(separatedBy: CharacterSet(charactersIn: "，,。！!\n")).first ?? text).prefix(14)
        
        // 默认在京都市中心附近随机微调坐标，方便地图展示
        let lat = 35.003 + Double.random(in: -0.015...0.015)
        let lng = 135.768 + Double.random(in: -0.015...0.015)
        
        let newItem = InspirationItem(
            name: String(cleanTitle),
            category: category,
            estimatedCost: cost,
            note: text,
            latitude: lat,
            longitude: lng,
            voterIDs: [currentMemberID]
        )
        inspirations.insert(newItem, at: 0)
        saveData()
    }
    
    func promoteToItinerary(item: InspirationItem, day: Int) {
        let newStop = ItineraryItem(
            day: day,
            time: "14:00",
            name: item.name,
            category: item.category,
            latitude: item.latitude,
            longitude: item.longitude,
            voucherNote: item.note
        )
        itinerary.append(newStop)
        saveData()
    }
    
    // MARK: - 2. 行程单逻辑
    func items(for day: Int) -> [ItineraryItem] {
        itinerary.filter { $0.day == day }
    }
    
    func moveItinerary(day: Int, from source: IndexSet, to destination: Int) {
        var dayItems = items(for: day)
        dayItems.move(fromOffsets: source, toOffset: destination)
        itinerary.removeAll { $0.day == day }
        itinerary.append(contentsOf: dayItems)
        saveData()
    }
    
    func updateVoucher(for itemID: UUID, note: String) {
        if let idx = itinerary.firstIndex(where: { $0.id == itemID }) {
            itinerary[idx].voucherNote = note
            saveData()
        }
    }
    
    // MARK: - 3. AA 记账与贪心清算算法
    var totalSpendCNY: Double {
        expenses.reduce(0) { $0 + $1.amountInCNY }
    }
    
    func addExpense(title: String, amount: Double, currency: Currency, payerID: String, splitIDs: Set<String>) {
        guard !splitIDs.isEmpty else { return }
        let exp = Expense(title: title, amount: amount, currency: currency, payerID: payerID, splitMemberIDs: splitIDs)
        expenses.insert(exp, at: 0)
        saveData()
    }
    
    /// 一句话速记解析（例如："拉面 3000日元" 或 "打车 80"）
    func quickAddExpense(text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        let currency: Currency = trimmed.contains("日元") || trimmed.uppercased().contains("JPY") ? .jpy :
                                 (trimmed.contains("美元") || trimmed.uppercased().contains("USD") ? .usd : .cny)
        
        let regex = try? NSRegularExpression(pattern: "[0-9]+(\\.[0-9]+)?")
        let nsRange = NSRange(trimmed.startIndex..., in: trimmed)
        let match = regex?.firstMatch(in: trimmed, range: nsRange)
        let amountStr = match.flatMap { Range($0.range, in: trimmed).map { String(trimmed[$0]) } } ?? "0"
        let amount = Double(amountStr) ?? 0
        guard amount > 0 else { return }
        
        let title = trimmed.replacingOccurrences(of: amountStr, with: "")
            .replacingOccurrences(of: "日元", with: "")
            .replacingOccurrences(of: "美元", with: "")
            .replacingOccurrences(of: "元", with: "")
            .trimmingCharacters(in: .whitespaces)
        
        addExpense(
            title: title.isEmpty ? "旅行消费" : title,
            amount: amount,
            currency: currency,
            payerID: currentMemberID,
            splitIDs: Set(members.map { $0.id })
        )
    }
    
    /// 核心算法：计算最少转账次数的最优清算路径
    func calculateSettlements() -> [SettlementTransfer] {
        var balances: [String: Double] = [:]
        for m in members { balances[m.id] = 0.0 }
        
        for exp in expenses {
            let total = exp.amountInCNY
            balances[exp.payerID, default: 0] += total
            let share = total / Double(exp.splitMemberIDs.count)
            for id in exp.splitMemberIDs {
                balances[id, default: 0] -= share
            }
        }
        
        var debtors: [(String, Double)] = []
        var creditors: [(String, Double)] = []
        
        for (id, bal) in balances {
            if bal < -0.01 { debtors.append((id, -bal)) }
            else if bal > 0.01 { creditors.append((id, bal)) }
        }
        
        debtors.sort { $0.1 > $1.1 }
        creditors.sort { $0.1 > $1.1 }
        
        var transfers: [SettlementTransfer] = []
        var i = 0, j = 0
        
        while i < debtors.count && j < creditors.count {
            let amount = min(debtors[i].1, creditors[j].1)
            if let fromM = members.first(where: { $0.id == debtors[i].0 }),
               let toM = members.first(where: { $0.id == creditors[j].0 }) {
                transfers.append(SettlementTransfer(from: fromM, to: toM, amountCNY: amount))
            }
            debtors[i].1 -= amount
            creditors[j].1 -= amount
            if debtors[i].1 < 0.01 { i += 1 }
            if creditors[j].1 < 0.01 { j += 1 }
        }
        return transfers
    }
    
    // MARK: - 4. 清单与导出
    func toggleChecklist(id: UUID) {
        if let idx = checklist.firstIndex(where: { $0.id == id }) {
            checklist[idx].isDone.toggle()
            saveData()
        }
    }
    
    func addChecklist(title: String) {
        guard !title.isEmpty else { return }
        checklist.append(ChecklistItem(title: title, assigneeName: currentMember.name))
        saveData()
    }
    
    func exportMarkdownSummary() -> String {
        var md = "# \(tripName) 协作汇总\n\n"
        for day in 1...3 {
            md += "## Day \(day)\n"
            for item in items(for: day) {
                md += "- **\(item.time)** \(item.name) (\(item.category.rawValue))\n"
                if !item.voucherNote.isEmpty { md += "  > 凭证/备注：\(item.voucherNote)\n" }
            }
            md += "\n"
        }
        md += "## AA 清算方案（总花费 ¥\(String(format: "%.1f", totalSpendCNY))）\n"
        let settlements = calculateSettlements()
        if settlements.isEmpty {
            md += "- 账目已结清！\n"
        } else {
            for s in settlements {
                md += "- \(s.from.name) ➡️ 转给 \(s.to.name)：**¥\(String(format: "%.1f", s.amountCNY))**\n"
            }
        }
        return md
    }
    
    // MARK: - 持久化存储
    struct Snapshot: Codable {
        var members: [Member]
        var inspirations: [InspirationItem]
        var itinerary: [ItineraryItem]
        var expenses: [Expense]
        var checklist: [ChecklistItem]
    }
    
    func saveData() {
        let snap = Snapshot(members: members, inspirations: inspirations, itinerary: itinerary, expenses: expenses, checklist: checklist)
        if let encoded = try? JSONEncoder().encode(snap) {
            UserDefaults.standard.set(encoded, forKey: saveKey)
        }
    }
    
    private func loadData() {
        if let data = UserDefaults.standard.data(forKey: saveKey),
           let snap = try? JSONDecoder().decode(Snapshot.self, from: data) {
            self.members = snap.members
            self.inspirations = snap.inspirations
            self.itinerary = snap.itinerary
            self.expenses = snap.expenses
            self.checklist = snap.checklist
            return
        }
        seedMockData()
    }
    
    func seedMockData() {
        members = [
            Member(id: "m1", name: "小明", avatar: "🧑‍💻", role: "主理人 (J人)"),
            Member(id: "m2", name: "小红", avatar: "📸", role: "摄影担当"),
            Member(id: "m3", name: "阿杰", avatar: "🍜", role: "干饭担当")
        ]
        inspirations = [
            InspirationItem(name: "弘烤肉 (先斗町店)", category: .food, estimatedCost: 350, note: "小红书爆火和牛，需提前两周预约靠窗位", latitude: 35.0061, longitude: 135.7711, voterIDs: ["m1", "m2", "m3"]),
            InspirationItem(name: "岚山小火车", category: .play, estimatedCost: 60, note: "5号车厢无玻璃最出片", latitude: 35.0183, longitude: 135.6813, voterIDs: ["m1", "m2"]),
            InspirationItem(name: "% Arabica 岚山店", category: .food, estimatedCost: 45, note: "渡月桥边排队喝拿铁", latitude: 35.0138, longitude: 135.6761, voterIDs: ["m2"])
        ]
        itinerary = [
            ItineraryItem(day: 1, time: "10:00", name: "清水寺 & 二年坂", category: .play, latitude: 34.9949, longitude: 135.7850, voucherNote: "早点去避开旅行团，门票现场买 400 日元"),
            ItineraryItem(day: 1, time: "13:30", name: "祇园花见小路", category: .play, latitude: 35.0037, longitude: 135.7756, voucherNote: "禁止在私人小巷拍照"),
            ItineraryItem(day: 1, time: "18:00", name: "鸭川民宿 Check-in", category: .stay, latitude: 35.0085, longitude: 135.7705, voucherNote: "Airbnb 订单号 #HM8829，大门密码：2026#，WiFi：Kyoto5G"),
            ItineraryItem(day: 2, time: "09:30", name: "伏见稻荷大社", category: .play, latitude: 34.9671, longitude: 135.7727, voucherNote: "千本鸟居走一半拍完照即可折返"),
            ItineraryItem(day: 3, time: "11:00", name: "锦市场扫街", category: .food, latitude: 35.0050, longitude: 135.7649, voucherNote: "边走边吃不礼貌，需在店门口吃完")
        ]
        expenses = [
            Expense(title: "鸭川整栋民宿 2 晚", amount: 2400, currency: .cny, payerID: "m1", splitMemberIDs: ["m1", "m2", "m3"]),
            Expense(title: "机场快线 Haruka", amount: 9000, currency: .jpy, payerID: "m2", splitMemberIDs: ["m1", "m2", "m3"]),
            Expense(title: "一兰拉面夜宵", amount: 4200, currency: .jpy, payerID: "m3", splitMemberIDs: ["m1", "m3"])
        ]
        checklist = [
            ChecklistItem(title: "护照 & 签证打印件", isDone: true, assigneeName: "全员"),
            ChecklistItem(title: "日本 eSIM 流量卡", isDone: true, assigneeName: "小明"),
            ChecklistItem(title: "兑换 5 万日元现金", isDone: false, assigneeName: "阿杰")
        ]
        saveData()
    }
}
