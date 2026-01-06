import SwiftUI
import Combine

class ImageLoader: ObservableObject {
    @Published var image: UIImage?
    private let urlString: String
    private var cancellable: AnyCancellable?
    
    // Memory Cache
    private static let imageCache = NSCache<NSString, UIImage>()
    
    // Disk Cache Directory
    private static let cacheDirectory: URL = {
        let urls = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)
        let cacheDir = urls[0].appendingPathComponent("ImageCache")
        try? FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
        return cacheDir
    }()
    
    init(urlString: String) {
        self.urlString = urlString
        loadImage()
    }
    
    func loadImage() {
        guard let url = URL(string: urlString) else { return }
        
        // 1. Check Memory Cache
        if let cachedImage = Self.imageCache.object(forKey: urlString as NSString) {
            self.image = cachedImage
            return
        }
        
        // 2. Check Disk Cache
        let diskPath = Self.cacheDirectory.appendingPathComponent(diskFilename(for: urlString))
        if let data = try? Data(contentsOf: diskPath), let diskImage = UIImage(data: data) {
            // Store back to memory for faster access next time
            Self.imageCache.setObject(diskImage, forKey: urlString as NSString)
            self.image = diskImage
            return
        }
        
        // 3. Fetch from Network
        cancellable = URLSession.shared.dataTaskPublisher(for: url)
            .map { UIImage(data: $0.data) }
            .replaceError(with: nil)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] downloadedImage in
                guard let self = self, let image = downloadedImage else { return }
                
                // Save to Memory
                Self.imageCache.setObject(image, forKey: self.urlString as NSString)
                
                // Save to Disk
                self.saveToDisk(image: image, filename: self.diskFilename(for: self.urlString))
                
                self.image = image
            }
    }
    
    private func saveToDisk(image: UIImage, filename: String) {
        DispatchQueue.global(qos: .background).async {
            guard let data = image.jpegData(compressionQuality: 0.8) else { return }
            let fileURL = Self.cacheDirectory.appendingPathComponent(filename)
            try? data.write(to: fileURL)
        }
    }
    
    private func diskFilename(for urlString: String) -> String {
        // Simple sanitization: use hash or base64. 
        // Here we just base64 code the whole string to make it filesystem safe.
        guard let data = urlString.data(using: .utf8) else { return "img_\(urlString.hashValue)" }
        return data.base64EncodedString()
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "+", with: "-")
    }
}
