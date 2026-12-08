import SwiftUI
import MapKit

struct ItineraryView: View {
    @Environment(TripStore.self) var store
    @State private var selectedDay: Int = 1
    @State private var expandedID: UUID?
    @State private var editingNote: String = ""
    
    var dayItems: [ItineraryItem] {
        store.items(for: selectedDay)
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // 顶部 MapKit 交互地图 + 路线连线
                Map {
                    ForEach(Array(dayItems.enumerated()), id: \.element.id) { index, item in
                        Marker("\(index + 1). \(item.name)", coordinate: item.coordinate)
                            .tint(.orange)
                    }
                    if dayItems.count > 1 {
                        MapPolyline(coordinates: dayItems.map { $0.coordinate })
                            .stroke(.orange, lineWidth: 3)
                    }
                }
                .frame(height: 210)
                
                // Day 切换器
                Picker("选择天数", selection: $selectedDay) {
                    Text("Day 1").tag(1)
                    Text("Day 2").tag(2)
                    Text("Day 3").tag(3)
                }
                .pickerStyle(.segmented)
                .padding()
                
                // 可拖拽排序的行程时间轴
                List {
                    ForEach(dayItems) { item in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(item.time)
                                    .font(.caption.monospacedDigit().bold())
                                    .padding(6)
                                    .background(Color.orange.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                                
                                Text(item.name)
                                    .font(.headline)
                                Spacer()
                                Image(systemName: expandedID == item.id ? "chevron.up" : "chevron.down")
                                    .foregroundStyle(.secondary)
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                withAnimation {
                                    if expandedID == item.id {
                                        expandedID = nil
                                    } else {
                                        expandedID = item.id
                                        editingNote = item.voucherNote
                                    }
                                }
                            }
                            
                            // 展开查看/编辑共享凭证与密码
                            if expandedID == item.id {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("共享凭证 / 门锁密码 / 备注")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    TextField("输入预订号或密码...", text: $editingNote, axis: .vertical)
                                        .textFieldStyle(.roundedBorder)
                                        .font(.footnote)
                                    Button("保存凭证") {
                                        store.updateVoucher(for: item.id, note: editingNote)
                                        expandedID = nil
                                    }
                                    .font(.caption.bold())
                                    .buttonStyle(.borderedProminent)
                                    .tint(.orange)
                                }
                                .padding(.top, 4)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .onMove { source, destination in
                        store.moveItinerary(day: selectedDay, from: source, to: destination)
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle(store.tripName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    EditButton()
                }
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: store.exportMarkdownSummary()) {
                        Label("分享", systemImage: "square.and.arrow.up")
                    }
                }
            }
        }
    }
}
