//
//  RegistrationSuccessView.swift
//  ThriveUp
//
//  Registration success popup with QR code display
//

import SwiftUI

struct RegistrationSuccessView: View {
    let qrCode: String
    let ticketNumber: String
    let eventTitle: String
    let onDismiss: () -> Void
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()
                
                // Success Animation
                ZStack {
                    Circle()
                        .fill(Color.green.opacity(0.2))
                        .frame(width: 120, height: 120)
                    
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.green)
                }
                .padding(.bottom, 8)
                
                // Success Message
                VStack(spacing: 8) {
                    Text("Registration Successful!")
                        .font(.title)
                        .fontWeight(.bold)
                    
                    Text("You're registered for")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Text(eventTitle)
                        .font(.headline)
                        .foregroundColor(.brandPrimary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                
                // QR Code
                VStack(spacing: 12) {
                    Text("Your Event QR Code")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    if let qrImage = generateQRCodeImage(from: qrCode) {
                        Image(uiImage: qrImage)
                            .interpolation(.none)
                            .resizable()
                            .frame(width: 200, height: 200)
                            .padding()
                            .background(Color.white)
                            .cornerRadius(16)
                            .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
                    } else {
                        Rectangle()
                            .fill(Color.gray.opacity(0.2))
                            .frame(width: 200, height: 200)
                            .cornerRadius(16)
                            .overlay(
                                Text("QR Code")
                                    .foregroundColor(.secondary)
                            )
                    }
                    
                    // Ticket Number
                    VStack(spacing: 4) {
                        Text("Ticket Number")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(ticketNumber)
                            .font(.headline)
                            .fontWeight(.semibold)
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                }
                
                // Info Text
                VStack(spacing: 8) {
                    HStack {
                        Image(systemName: "info.circle.fill")
                            .foregroundColor(.blue)
                        Text("Save this QR code for event check-in")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    Text("You can view this anytime in your profile")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                .background(Color.blue.opacity(0.1))
                .cornerRadius(12)
                .padding(.horizontal)
                
                Spacer()
                
                // Continue Button
                Button(action: {
                    onDismiss()
                }) {
                    HStack {
                        Image(systemName: "arrow.right.circle.fill")
                        Text("Continue to Discover")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.brandPrimary)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .padding(.horizontal)
                .padding(.bottom)
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        onDismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.gray)
                    }
                }
            }
        }
    }
    
    // MARK: - QR Code Image Generation
    
    private func generateQRCodeImage(from string: String) -> UIImage? {
        // If string is already base64 encoded PNG data
        if let imageData = Data(base64Encoded: string),
           let image = UIImage(data: imageData) {
            return image
        }
        
        // Otherwise generate QR code from string
        let data = string.data(using: .utf8)!
        
        guard let qrFilter = CIFilter(name: "CIQRCodeGenerator") else {
            return nil
        }
        
        qrFilter.setValue(data, forKey: "inputMessage")
        qrFilter.setValue("H", forKey: "inputCorrectionLevel")
        
        guard let qrImage = qrFilter.outputImage else {
            return nil
        }
        
        let transform = CGAffineTransform(scaleX: 10, y: 10)
        let scaledImage = qrImage.transformed(by: transform)
        
        let context = CIContext()
        guard let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) else {
            return nil
        }
        
        return UIImage(cgImage: cgImage)
    }
}
