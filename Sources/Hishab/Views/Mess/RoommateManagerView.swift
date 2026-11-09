import SwiftUI
import SwiftData

public struct RoommateManagerView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState

    @Query private var roommates: [Roommate]

    @State private var name: String = ""
    @State private var phone: String = ""
    @State private var roomNumber: String = ""
    @State private var selectedColorHex: String = "#3B82F6"
    @State private var errorMessage: String? = nil

    private let avatarColors = [
        "#3B82F6", "#10B981", "#F59E0B", "#EF4444", "#8B5CF6", "#EC4899", "#06B6D4"
    ]

    public init() {}

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section(header: Text(useBangla ? "নতুন রুমমেট যুক্ত করুন" : "Add Roommate")) {
                    TextField(useBangla ? "নাম (যেমন: তানভীর, সাকিব)" : "Name (e.g. Tanvir, Sakib)", text: $name)
                    TextField(useBangla ? "মোবাইল নম্বর (ঐচ্ছিক)" : "Phone Number (Optional)", text: $phone)
                        .keyboardType(.phonePad)
                    TextField(useBangla ? "রুম নম্বর (যেমন: Room 3B)" : "Room Number (e.g. Room 3B)", text: $roomNumber)

                    HStack {
                        Text("Avatar Color")
                        Spacer()
                        HStack(spacing: 8) {
                            ForEach(avatarColors, id: \.self) { colorHex in
                                Circle()
                                    .fill(Color(hex: colorHex))
                                    .frame(width: 24, height: 24)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.white, lineWidth: selectedColorHex == colorHex ? 2 : 0)
                                    )
                                    .onTapGesture {
                                        selectedColorHex = colorHex
                                    }
                            }
                        }
                    }

                    if let err = errorMessage {
                        Text(err)
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.dangerRed)
                    }

                    Button("Save Roommate") {
                        saveRoommate()
                    }
                    .font(HishabFont.headline)
                    .foregroundColor(HishabColor.primaryIndigo)
                }

                Section(header: Text(useBangla ? "বর্তমান রুমমেটদের তালিকা" : "Existing Roommates")) {
                    ForEach(roommates) { rm in
                        HStack {
                            Circle()
                                .fill(Color(hex: rm.avatarColorHex))
                                .frame(width: 32, height: 32)
                                .overlay(
                                    Text(rm.name.prefix(1))
                                        .font(HishabFont.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(.white)
                                )

                            VStack(alignment: .leading, spacing: 2) {
                                Text(rm.name)
                                    .font(HishabFont.headline)
                                if let room = rm.roomNumber {
                                    Text(room)
                                        .font(HishabFont.caption)
                                        .foregroundColor(HishabColor.textSecondary)
                                }
                            }

                            Spacer()

                            if rm.isCurrentUser {
                                Text("You")
                                    .font(HishabFont.caption)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(HishabColor.softBlueSubtle)
                                    .foregroundColor(HishabColor.softBlue)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                    .onDelete(perform: deleteRoommate)
                }
            }
            .navigationTitle(useBangla ? "রুমমেট ব্যবস্থাপনা" : "Roommates")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func saveRoommate() {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Please enter a valid name."
            return
        }

        let rm = Roommate(
            name: name,
            phone: phone.isEmpty ? nil : phone,
            roomNumber: roomNumber.isEmpty ? nil : roomNumber,
            avatarColorHex: selectedColorHex,
            isCurrentUser: false
        )
        modelContext.insert(rm)
        try? modelContext.save()

        name = ""
        phone = ""
        roomNumber = ""
        errorMessage = nil
    }

    private func deleteRoommate(at offsets: IndexSet) {
        for index in offsets {
            let rm = roommates[index]
            if !rm.isCurrentUser {
                modelContext.delete(rm)
            }
        }
        try? modelContext.save()
    }
}

