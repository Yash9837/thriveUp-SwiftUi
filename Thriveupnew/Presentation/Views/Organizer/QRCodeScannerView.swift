//
//  QRCodeScannerView.swift
//  ThriveUp
//
//  QR Code scanner for organizers to check in attendees
//

import SwiftUI
import AVFoundation

struct QRCodeScannerView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var registrationRepository = RegistrationRepository()
    
    let event: EventModel
    
    @State private var scannedCode: String?
    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @State private var isProcessing = false
    @State private var checkedInCount = 0
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Camera Preview
                QRScannerViewRepresentable(scannedCode: $scannedCode)
                    .edgesIgnoringSafeArea(.all)
                
                // Overlay
                VStack {
                    Spacer()
                    
                    // Scanning Frame
                    Rectangle()
                        .strokeBorder(Color.brandPrimary, lineWidth: 3)
                        .frame(width: 250, height: 250)
                    
                    Spacer()
                    
                    // Info Card
                    VStack(spacing: 12) {
                        Text("Scan Ticket QR Code")
                            .font(.headline)
                            .foregroundColor(.white)
                        
                        Text("Align the QR code within the frame")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.8))
                        
                        HStack(spacing: 20) {
                            VStack(spacing: 4) {
                                Text("\(event.attendanceCount)")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                Text("Registered")
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.8))
                            }
                            
                            Divider()
                                .frame(height: 40)
                                .background(Color.white.opacity(0.3))
                            
                            VStack(spacing: 4) {
                                Text("\(checkedInCount)")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.green)
                                Text("Checked In")
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.8))
                            }
                        }
                    }
                    .padding()
                    .background(Color.black.opacity(0.7))
                    .cornerRadius(16)
                    .padding()
                }
                
                // Processing Overlay
                if isProcessing {
                    Color.black.opacity(0.5)
                        .edgesIgnoringSafeArea(.all)
                    
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.5)
                }
            }
            .navigationTitle("Check-In Scanner")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                }
            }
            .alert(alertTitle, isPresented: $showAlert) {
                Button("OK") {
                    // Reset to allow scanning next ticket
                    scannedCode = nil
                }
            } message: {
                Text(alertMessage)
            }
            .onChange(of: scannedCode) { newValue in
                if let code = newValue, !isProcessing {
                    processScannedCode(code)
                }
            }
            .task {
                await loadCheckedInCount()
            }
        }
    }
    
    // MARK: - Process Scanned Code
    
    private func processScannedCode(_ code: String) {
        isProcessing = true
        
        Task {
            do {
                // Parse JSON from QR code
                guard let data = code.data(using: .utf8),
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: String],
                      let ticketId = json["ticketId"],
                      let eventId = json["eventId"],
                      let userName = json["userName"] else {
                    await showError(title: "Invalid QR Code", message: "This QR code is not a valid event ticket.")
                    return
                }
                
                // Verify event matches
                guard eventId == event.id else {
                    await showError(title: "Wrong Event", message: "This ticket is for a different event.")
                    return
                }
                
                // Find registration by ticket number
                let registrations = try await registrationRepository.fetchEventRegistrations(eventId: eventId)
                guard let registration = registrations.first(where: { $0.ticketNumber == ticketId }) else {
                    await showError(title: "Ticket Not Found", message: "This ticket is not registered for this event.")
                    return
                }
                
                // Check if already checked in
                // Note: We'd need to add hasCheckedIn to RegistrationModel or check another way
                
                // Check in the attendee
                try await registrationRepository.checkInRegistration(registrationId: registration.id)
                
                // Update UI
                await MainActor.run {
                    checkedInCount += 1
                    isProcessing = false
                    alertTitle = "✅ Check-In Successful"
                    alertMessage = "\(userName) has been checked in successfully!"
                    showAlert = true
                }
                
            } catch {
                await showError(title: "Check-In Failed", message: error.localizedDescription)
            }
        }
    }
    
    private func showError(title: String, message: String) async {
        await MainActor.run {
            isProcessing = false
            alertTitle = title
            alertMessage = message
            showAlert = true
        }
    }
    
    private func loadCheckedInCount() async {
        do {
            let checkedIn = try await registrationRepository.fetchCheckedInRegistrations(eventId: event.id)
            await MainActor.run {
                checkedInCount = checkedIn.count
            }
        } catch {
            print("Error loading checked-in count: \(error)")
        }
    }
}

// MARK: - QR Scanner View Representable

struct QRScannerViewRepresentable: UIViewControllerRepresentable {
    @Binding var scannedCode: String?
    
    func makeUIViewController(context: Context) -> QRScannerViewController {
        let controller = QRScannerViewController()
        controller.delegate = context.coordinator
        return controller
    }
    
    func updateUIViewController(_ uiViewController: QRScannerViewController, context: Context) {
        // No updates needed
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, QRScannerViewControllerDelegate {
        var parent: QRScannerViewRepresentable
        
        init(_ parent: QRScannerViewRepresentable) {
            self.parent = parent
        }
        
        func didScanCode(_ code: String) {
            parent.scannedCode = code
        }
    }
}

// MARK: - QR Scanner View Controller

protocol QRScannerViewControllerDelegate: AnyObject {
    func didScanCode(_ code: String)
}

class QRScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    weak var delegate: QRScannerViewControllerDelegate?
    
    private var captureSession: AVCaptureSession!
    private var previewLayer: AVCaptureVideoPreviewLayer!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupCamera()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if captureSession?.isRunning == false {
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                self?.captureSession?.startRunning()
            }
        }
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if captureSession?.isRunning == true {
            captureSession.stopRunning()
        }
    }
    
    private func setupCamera() {
        captureSession = AVCaptureSession()
        
        guard let videoCaptureDevice = AVCaptureDevice.default(for: .video) else {
            print("Failed to get camera device")
            return
        }
        
        let videoInput: AVCaptureDeviceInput
        
        do {
            videoInput = try AVCaptureDeviceInput(device: videoCaptureDevice)
        } catch {
            print("Failed to create video input: \(error)")
            return
        }
        
        if captureSession.canAddInput(videoInput) {
            captureSession.addInput(videoInput)
        } else {
            print("Could not add video input")
            return
        }
        
        let metadataOutput = AVCaptureMetadataOutput()
        
        if captureSession.canAddOutput(metadataOutput) {
            captureSession.addOutput(metadataOutput)
            
            metadataOutput.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
            metadataOutput.metadataObjectTypes = [.qr]
        } else {
            print("Could not add metadata output")
            return
        }
        
        previewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
        previewLayer.frame = view.layer.bounds
        previewLayer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(previewLayer)
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.captureSession.startRunning()
        }
    }
    
    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        if let metadataObject = metadataObjects.first,
           let readableObject = metadataObject as? AVMetadataMachineReadableCodeObject,
           let stringValue = readableObject.stringValue {
            
            // Haptic feedback
            AudioServicesPlaySystemSound(SystemSoundID(kSystemSoundID_Vibrate))
            
            // Notify delegate
            delegate?.didScanCode(stringValue)
        }
    }
}

