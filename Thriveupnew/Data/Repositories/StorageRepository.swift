//
//  StorageRepository.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import Foundation
import FirebaseStorage
import UIKit
import UniformTypeIdentifiers

class StorageRepository {
    
    private let storage = Storage.storage()
    
    enum StorageError: Error {
        case uploadFailed
        case invalidImage
        case urlRetrievalFailed
    }
    
    // MARK: - Upload Image
    
    func uploadImage(data: Data, folder: String) async throws -> String {
        let filename = UUID().uuidString + ".jpg"
        let ref = storage.reference().child(folder).child(filename)
        
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        
        do {
            _ = try await ref.putDataAsync(data, metadata: metadata)
            let url = try await ref.downloadURL()
            return url.absoluteString
        } catch {
            print("❌ Failed to upload image: \(error.localizedDescription)")
            throw StorageError.uploadFailed
        }
    }
    
    // MARK: - Upload Video
    
    func uploadVideo(url: URL, folder: String) async throws -> String {
        let filename = UUID().uuidString + ".mov"
        let ref = storage.reference().child(folder).child(filename)
        
        let metadata = StorageMetadata()
        metadata.contentType = "video/quicktime"
        
        do {
            // Read data from URL
            let data = try Data(contentsOf: url)
            _ = try await ref.putDataAsync(data, metadata: metadata)
            let downloadURL = try await ref.downloadURL()
            return downloadURL.absoluteString
        } catch {
            print("❌ Failed to upload video: \(error.localizedDescription)")
            throw StorageError.uploadFailed
        }
    }
    
    // MARK: - Upload Audio
    
    func uploadAudio(url: URL, folder: String) async throws -> String {
        let filename = UUID().uuidString + ".m4a"
        let ref = storage.reference().child(folder).child(filename)
        
        let metadata = StorageMetadata()
        metadata.contentType = "audio/m4a"
        
        do {
            let data = try Data(contentsOf: url)
            _ = try await ref.putDataAsync(data, metadata: metadata)
            let downloadURL = try await ref.downloadURL()
            return downloadURL.absoluteString
        } catch {
            print("❌ Failed to upload audio: \(error.localizedDescription)")
            throw StorageError.uploadFailed
        }
    }

    // MARK: - Upload File

    func uploadFile(url: URL, folder: String) async throws -> String {
        let ext = url.pathExtension.isEmpty ? "bin" : url.pathExtension
        let filename = UUID().uuidString + "." + ext
        let ref = storage.reference().child(folder).child(filename)

        let metadata = StorageMetadata()
        if let type = UTType(filenameExtension: ext), let mime = type.preferredMIMEType {
            metadata.contentType = mime
        } else {
            metadata.contentType = "application/octet-stream"
        }

        do {
            let data = try Data(contentsOf: url)
            _ = try await ref.putDataAsync(data, metadata: metadata)
            let downloadURL = try await ref.downloadURL()
            return downloadURL.absoluteString
        } catch {
            print("❌ Failed to upload file: \(error.localizedDescription)")
            throw StorageError.uploadFailed
        }
    }
}
