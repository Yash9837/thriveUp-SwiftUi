import SwiftUI

struct CachedAsyncImage<Content: View, Placeholder: View>: View {
    @StateObject private var loader: ImageLoader
    private let content: (Image) -> Content
    private let placeholder: () -> Placeholder
    
    init(
        url: URL?,
        @ViewBuilder content: @escaping (Image) -> Content,
        @ViewBuilder placeholder: @escaping () -> Placeholder
    ) {
        _loader = StateObject(wrappedValue: ImageLoader(urlString: url?.absoluteString ?? ""))
        self.content = content
        self.placeholder = placeholder
    }
    
    var body: some View {
        if let image = loader.image {
            content(Image(uiImage: image))
        } else {
            ZStack {
                placeholder()
                ProgressView()
                    .tint(.thriveOrange)
            }
        }
    }
}
