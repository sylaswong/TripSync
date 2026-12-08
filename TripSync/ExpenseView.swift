import SwiftUI
import UIKit

struct ExpenseView: View {
    @Environment(TripStore.self) var store
    @State private var quickText: String = ""
    @State private var showAddSheet: Bool = false
    @State private var copiedToast: Bool = false
    
    var body: some View {
        NavigationStack {
            List {
                // 最优清算方案卡片
                Section("最优清算方案（总计 ¥\(String(format: "%.1f", store.totalSpendCNY))）") {
                    let settlements = store.calculateSettlements()
                    if settlements.isEmpty {
                        Text("🎉 账目已全部结清")
                            .foregroundStyle(.green)
                    } else {
                        ForEach(settlements) { s in
                            HStack {
                                Text("\(s.from.avatar) \(s.from.name)")
                                    .bold()
                                Image(systemName: "arrow.right")
                                    .foregroundStyle(.orange)
                                Text("\(s.to.avatar) \(s.to.name)")
                                    .bold()
                                Spacer()
                                Text("¥\(String(format: "%.1f", s.amountCNY))")
                                    .font(.headline)
                                    .foregroundStyle(.orange)
                            }
                        }
                        Button {
                            let text = settlements.map { "\($0.from.name) 转给 \($0.to.name) ¥\(String(format: "%.1f", $0.amountCNY))" }.joined(separator: "\n")
                            UIPasteboard.general.string = "【\(store.tripName) AA清算】\n" + text
                            copiedToast = true
                        } label: {
                            Label(copiedToast ? "已复制清算方案" : "一键复制发微信群", systemImage: "doc.on.doc")
                                .frame(maxWidth: .infinity)
                        }
                        .tint(.orange)
                    }
                }
                
                // 一句话速记
                Section("一句话速记（默认当前人付款、全员均摊）") {
                    HStack {
                        TextField("如：拉面 3200日元 或 打车 60", text: $quickText)
                        Button("记一笔") {
                            store.quickAddExpense(text: quickText)
                            quickText = ""
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)
                        .disabled(quickText.isEmpty)
                    }
                }
                
                // 账单明细
                Section("消费明细") {
                    ForEach(store.expenses) { exp in
                        let payer = store.members.first { $0.id == exp.payerID }?.name ?? "未知"
                        HStack {
                            VStack(alignment: .leading) {
                                Text(exp.title).font(.headline)
                                Text("\(payer) 付款 · \(exp.splitMemberIDs.count) 人均摊")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing) {
                                Text("\(exp.currency.symbol)\(String(format: "%.0f", exp.amount))")
                                    .bold()
                                if exp.currency != .cny {
                                    Text("≈ ¥\(String(format: "%.1f", exp.amountInCNY))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("AA 记账")
            .toolbar {
                Button { showAddSheet = true } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(.orange)
                }
            }
            .sheet(isPresented: $showAddSheet) {
                AddExpenseSheet()
            }
        }
    }
}

struct AddExpenseSheet: View {
    @Environment(TripStore.self) var store
    @Environment(\.dismiss) var dismiss
    
    @State private var title: String = ""
    @State private var amountText: String = ""
    @State private var currency: Currency = .cny
    @State private var payerID: String = "m1"
    @State private var splitIDs: Set<String> = ["m1", "m2", "m3"]
    
    var body: some View {
        NavigationStack {
            Form {
                TextField("消费项目（如：烤肉、门票）", text: $title)
                HStack {
                    TextField("金额", text: $amountText)
                        .keyboardType(.decimalPad)
                    Picker("币种", selection: $currency) {
                        ForEach(Currency.allCases, id: \.self) { c in
                            Text(c.rawValue).tag(c)
                        }
                    }
                    .labelsHidden()
                }
                Picker("付款人", selection: $payerID) {
                    ForEach(store.members) { m in
                        Text("\(m.avatar) \(m.name)").tag(m.id)
                    }
                }
                Section("参与分摊人员") {
                    ForEach(store.members) { m in
                        Toggle("\(m.avatar) \(m.name)", isOn: Binding(
                            get: { splitIDs.contains(m.id) },
                            set: { isOn in
                                if isOn { splitIDs.insert(m.id) } else { splitIDs.remove(m.id) }
                            }
                        ))
                    }
                }
            }
            .navigationTitle("新增账单")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        if let amt = Double(amountText), amt > 0, !title.isEmpty {
                            store.addExpense(title: title, amount: amt, currency: currency, payerID: payerID, splitIDs: splitIDs)
                            dismiss()
                        }
                    }
                    .disabled(title.isEmpty || (Double(amountText) ?? 0) <= 0 || splitIDs.isEmpty)
                }
            }
            .onAppear { payerID = store.currentMemberID }
        }
    }
}
