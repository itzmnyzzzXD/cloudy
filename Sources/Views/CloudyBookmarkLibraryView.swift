import SwiftUI

struct CloudyBookmarkLibraryView: View {
    @EnvironmentObject private var settings: CloudySettings
    @Environment(\.dismiss) private var dismiss
    @State private var showingAddBookmark = false
    @State private var title = ""
    @State private var address = ""
    @State private var validationMessage: String?

    var body: some View {
        NavigationStack {
            List {
                if settings.bookmarks.isEmpty {
                    ContentUnavailableView(
                        "No saved launches",
                        systemImage: "bookmark",
                        description: Text("Save a page from a browser session or add a web address here.")
                    )
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(settings.bookmarks) { bookmark in
                        HStack(spacing: 12) {
                            Image(systemName: "bookmark.fill")
                                .foregroundStyle(settings.theme.accent)
                                .frame(width: 36, height: 36)
                                .background(settings.theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 11))

                            VStack(alignment: .leading, spacing: 4) {
                                Text(bookmark.title)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(.primary)
                                Text(bookmark.url?.host ?? bookmark.urlString)
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.secondary.opacity(0.5))
                        }
                        .padding(.vertical, 5)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                settings.removeBookmark(bookmark)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                        .contextMenu {
                            Button(role: .destructive) {
                                settings.removeBookmark(bookmark)
                            } label: {
                                Label("Delete bookmark", systemImage: "trash")
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(red: 0.035, green: 0.045, blue: 0.07))
            .navigationTitle("Saved launches")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        title = ""
                        address = ""
                        validationMessage = nil
                        showingAddBookmark = true
                    } label: {
                        Image(systemName: "plus")
                            .fontWeight(.semibold)
                    }
                    .accessibilityLabel("Add bookmark")
                }
            }
            .sheet(isPresented: $showingAddBookmark) {
                addBookmarkSheet
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
        }
        .preferredColorScheme(.dark)
        .tint(settings.theme.accent)
    }

    private var addBookmarkSheet: some View {
        NavigationStack {
            Form {
                Section("Launch details") {
                    TextField("Name", text: $title)
                        .textInputAutocapitalization(.words)
                    TextField("https://example.com", text: $address)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                if let validationMessage {
                    Section {
                        Text(validationMessage)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }

                Section {
                    Text("Only web addresses using HTTPS or HTTP can be saved. Bookmarks stay on this device.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("New bookmark")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showingAddBookmark = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveBookmark() }
                        .disabled(address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .preferredColorScheme(.dark)
        .tint(settings.theme.accent)
    }

    private func saveBookmark() {
        let raw = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: raw),
              let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http",
              url.host != nil else {
            validationMessage = "Enter a valid HTTPS or HTTP web address."
            return
        }

        guard settings.addBookmark(title: title, url: url) else {
            validationMessage = "This address is already saved or cannot be used."
            return
        }

        showingAddBookmark = false
    }
}
