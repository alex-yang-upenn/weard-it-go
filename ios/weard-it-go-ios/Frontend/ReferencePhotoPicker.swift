import CoreGraphics
import PhotosUI
import SwiftUI

struct ReferencePhotoView: View {
    let data: Data
    var contentMode: ContentMode = .fit
    @State private var preview: CGImage?

    var body: some View {
        Group {
            if let preview {
                Image(decorative: preview, scale: 1).resizable().aspectRatio(contentMode: contentMode)
            } else {
                Rectangle().fill(FrontendStyle.accent.opacity(0.08)).overlay { ProgressView() }
            }
        }
        .task(id: data) {
            let decoded = await ReferencePhotoProcessor.shared.preview(data)
            guard !Task.isCancelled else { return }
            preview = decoded
        }
    }
}

struct ReferencePhotoPicker: View {
    @Binding var photo: ReferencePhoto?
    @Binding var loading: Bool
    @State private var selection: PhotosPickerItem?
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let photo {
                ReferencePhotoView(data: photo.imageData)
                    .frame(maxWidth: .infinity).frame(height: 210)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .accessibilityLabel("Selected reference photo")
            }
            PhotosPicker(selection: $selection, matching: .images) {
                Label(photo == nil ? "Choose a photo" : "Change photo", systemImage: "photo.on.rectangle")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }.buttonStyle(.bordered)
            if loading { ProgressView("Preparing photo…") }
            if let error { Text(error).font(.subheadline).foregroundStyle(.red) }
        }
        .task(id: selection) {
            guard let selection else { return }
            loading = true
            photo = nil
            error = nil
            do {
                guard let data = try await selection.loadTransferable(type: Data.self) else {
                    throw ReferencePhotoProcessor.PhotoError.unreadable
                }
                let prepared = try await ReferencePhotoProcessor.shared.prepare(data)
                guard !Task.isCancelled else { return }
                photo = prepared
            } catch {
                guard !Task.isCancelled else { return }
                self.error = "That photo couldn’t be opened. Please choose another photo."
            }
            loading = false
        }
    }
}
