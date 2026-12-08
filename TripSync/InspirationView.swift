import SwiftUI

struct InspirationView: View {
    @Environment(TripStore.self) var store
    @State private var rawInput: String = ""
    @State private var selectedItemForDay: InspirationItem?
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                // 粘贴解析栏
                HStack(spacing: 8) {
                    TextField("粘贴小红书/点评攻略，如：叙叙苑烤肉 人均400", text: $rawInput)
                        .textFieldStyle(.roundedBorder)
                    Button("提取") {
                        store.parseAndAddInspiration(rawText: rawInput)
                        rawInput = ""
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    .disabled(rawInput.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding(.horizontal)
                .padding(.top, 8)
                
                // 投票排序列表
                List {
                    ForEach(store.sortedInspirations) { item in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Label(item.category.rawValue, systemImage: item.category.icon)
                                    .font(.caption.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.orange.opacity(0.15))
                                    .foregroundStyle(.orange)
                                    .clipShape(Capsule())
                                
                                Text(item.name)
                                    .font(.headline)
                                Spacer()
                                Text("约 ¥\(item.estimatedCost)")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Text(item.note)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                            
                            HStack {
                                let hasVoted = item.voterIDs.contains(store.currentMemberID)
                                Button {
                                    withAnimation { store.toggleVote(for: item.id) }
                                } label: {
                                    Label("想去 (\(item.voterIDs.count))", systemImage: hasVoted ? "hand.thumbsup.fill" : "hand.thumbsup")
                                        .font(.subheadline.bold())
                                }
                                .buttonStyle(.bordered)
                                .tint(hasVoted ? .orange : .gray)
                                
                                Spacer()
                                
                                Button("加入行程") {
                                    selectedItemForDay = item
                                }
                                .font(.subheadline)
                                .foregroundStyle(.blue)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.insetGrouped)
            }
            .navigationTitle("灵感池 · \(store.currentMember.name)")
            .confirmationDialog("加入到哪一天？", isPresented: Binding(
                get: { selectedItemForDay != nil },
                set: { if !$0 { selectedItemForDay = nil } }
            )) {
                if let item = selectedItemForDay {
                    ForEach(1...3, id: \.self) { day in
                        Button("Day \(day)") {
                            store.promoteToItinerary(item: item, day: day)
                            selectedItemForDay = nil
                        }
                    }
                }
            }
        }
    }
}
