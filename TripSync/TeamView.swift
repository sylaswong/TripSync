import SwiftUI

struct TeamView: View {
    @Environment(TripStore.self) var store
    @State private var newChecklistTitle: String = ""
    
    var body: some View {
        NavigationStack {
            List {
                Section("切换当前体验视角（模拟多人协作）") {
                    ForEach(store.members) { member in
                        HStack {
                            Text(member.avatar).font(.title2)
                            VStack(alignment: .leading) {
                                Text(member.name).font(.headline)
                                Text(member.role).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if store.currentMemberID == member.id {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.orange)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            store.currentMemberID = member.id
                        }
                    }
                }
                
                Section("共享行前清单") {
                    ForEach(store.checklist) { item in
                        HStack {
                            Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(item.isDone ? .green : .gray)
                            Text(item.title)
                                .strikethrough(item.isDone)
                                .foregroundStyle(item.isDone ? .secondary : .primary)
                            Spacer()
                            Text(item.assigneeName)
                                .font(.caption)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.gray.opacity(0.15))
                                .clipShape(Capsule())
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            store.toggleChecklist(id: item.id)
                        }
                    }
                    
                    HStack {
                        TextField("添加待办（如：转换插头）", text: $newChecklistTitle)
                        Button("添加") {
                            store.addChecklist(title: newChecklistTitle)
                            newChecklistTitle = ""
                        }
                        .disabled(newChecklistTitle.isEmpty)
                    }
                }
                
                Section {
                    ShareLink(item: store.exportMarkdownSummary()) {
                        Label("导出完整 Markdown 行程与账单", systemImage: "doc.text")
                    }
                }
            }
            .navigationTitle("小队与清单")
        }
    }
}
