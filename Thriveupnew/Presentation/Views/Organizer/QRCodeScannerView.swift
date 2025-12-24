//
//  QRCodeScannerView.swift
//  ThriveUp
//
//  QR Code scanner for organizers to check in attendees
//  "Quirky & Lively" Premium Redesign - EXACT CreateEventView Style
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
    @State private var registeredCount = 0
    @State private var checkedInCount = 0
    @State private var animateEntry = false
    @State private var isBreathing = false
    
    var body: some View {
        ZStack {
            // Camera Preview - Full Screen
            QRScannerViewRepresentable(scannedCode: $scannedCode)
                .ignoresSafeArea()
            
            // Dark Overlay with cutout effect
            Color.black.opacity(0.6)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // MARK: - Header (EXACT CreateEventView Style)
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: -5) {
                        Text("Scan")
                            .font(.system(size: 20, weight: .black))
                            .foregroundStyle(.white.opacity(0.6))
                            .tracking(2)
                        Text("QR Code")
                            .font(.system(size: 42, weight: .black))
                            .foregroundStyle(.white)
                    }
                    Spacer()
                    
                    // Red Close Button (Like RESET)
                    Button {
                        let generator = UIImpactFeedbackGenerator(style: .medium)
                        generator.impactOccurred()
                        dismiss()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .bold))
                            Text("CLOSE")
                                .font(.system(size: 14, weight: .heavy))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.red)
                        .clipShape(Capsule())
                        .shadow(color: .red.opacity(0.4), radius: 8, x: 0, y: 4)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 60)
                .offset(y: animateEntry ? 0 : -30)
                .opacity(animateEntry ? 1 : 0)
                
                Spacer()
                
                // MARK: - Scanning Frame (Clean & Premium)
                ZStack {
                    // Outer glow pulse
                    RoundedRectangle(cornerRadius: 28)
                        .stroke(
                            LinearGradient(colors: [.white.opacity(0.6), .white.opacity(0.2)], startPoint: .top, endPoint: .bottom),
                            lineWidth: 3
                        )
                        .frame(width: 260, height: 260)
                        .blur(radius: isBreathing ? 8 : 4)
                    
                    // Main frame
                    RoundedRectangle(cornerRadius: 28)
                        .stroke(Color.white, lineWidth: 3)
                        .frame(width: 260, height: 260)
                    
                    // Center viewfinder
                    Image(systemName: "viewfinder")
                        .font(.system(size: 50, weight: .ultraLight))
                        .foregroundStyle(.white.opacity(0.3))
                }
                .scaleEffect(isBreathing ? 1.01 : 1.0)
                .scaleEffect(animateEntry ? 1 : 0.9)
                .opacity(animateEntry ? 1 : 0)
                
                Spacer()
                
                // MARK: - Bottom Card (Black Card Style)
                VStack(spacing: 0) {
                    // Event Info Row (Like Speaker Row)
                    HStack(spacing: 12) {
                        AsyncImage(url: URL(string: event.imageName)) { image in
                            image.resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 48, height: 48)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        } placeholder: {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.white.opacity(0.1))
                                .frame(width: 48, height: 48)
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(event.title)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            
                            Text(event.date)
                                .font(.system(size: 13))
                                .foregroundStyle(.white.opacity(0.6))
                        }
                        
                        Spacer()
                    }
                    .padding(20)
                    
                    Divider().background(Color.white.opacity(0.15))
                    
                    // Stats Row (Firebase Data)
                    HStack(spacing: 0) {
                        // Registered (fetched from Firebase)
                        VStack(spacing: 4) {
                            Text("\(registeredCount)")
                                .font(.system(size: 28, weight: .black))
                                .foregroundStyle(.white)
                            
                            Text("REGISTERED")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white.opacity(0.5))
                                .tracking(0.5)
                        }
                        .frame(maxWidth: .infinity)
                        
                        Rectangle()
                            .fill(Color.white.opacity(0.15))
                            .frame(width: 1, height: 50)
                        
                        // Checked In
                        VStack(spacing: 4) {
                            Text("\(checkedInCount)")
                                .font(.system(size: 28, weight: .black))
                                .foregroundStyle(.green)
                            
                            Text("CHECKED IN")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white.opacity(0.5))
                                .tracking(0.5)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.vertical, 20)
                    
                    Divider().background(Color.white.opacity(0.15))
                    
                    // Instruction (Like ABOUT section label style)
                    HStack(spacing: 12) {
                        Circle()
                            .fill(Color.thriveOrange)
                            .frame(width: 40, height: 40)
                            .overlay(
                                Image(systemName: "qrcode.viewfinder")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(.white)
                            )
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Align QR code within frame")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                            
                            Text("Scanning starts automatically")
                                .font(.system(size: 13))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        
                        Spacer()
                    }
                    .padding(20)
                }
                .background(
                    LinearGradient(colors: [Color(white: 0.15), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                .clipShape(RoundedRectangle(cornerRadius: 32))
                .shadow(color: .black.opacity(0.4), radius: 20, x: 0, y: -10)
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
                .offset(y: animateEntry ? 0 : 100)
                .opacity(animateEntry ? 1 : 0)
            }
            
            // MARK: - Processing Overlay
            if isProcessing {
                Color.black.opacity(0.75)
                    .ignoresSafeArea()
                
                VStack(spacing: 20) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.5)
                    
                    Text("Checking in...")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
        }
        .alert(alertTitle, isPresented: $showAlert) {
            Button("OK") { scannedCode = nil }
        } message: {
            Text(alertMessage)
        }
        .onChange(of: scannedCode) { newValue in
            if let code = newValue, !isProcessing {
                processScannedCode(code)
            }
        }
        .task { await loadCounts() }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                animateEntry = true
            }
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                isBreathing = true
            }
        }
    }
    
    // MARK: - Process Scanned Code
    
    private func processScannedCode(_ code: String) {
        isProcessing = true
        
        Task {
            do {
                // Fetch all registrations for this event
                let registrations = try await registrationRepository.fetchEventRegistrations(eventId: event.id)
                
                // Try to find the registration by different methods:
                // 1. By registration ID (the QR code contains the registrationId)
                // 2. By qrCode field (the stored QR code string)
                // 3. By ticketNumber
                var matchedRegistration: RegistrationModel?
                
                // Method 1: Direct ID match
                if let registration = registrations.first(where: { $0.id == code }) {
                    matchedRegistration = registration
                }
                // Method 2: Match by qrCode field
                else if let registration = registrations.first(where: { $0.qrCode == code }) {
                    matchedRegistration = registration
                }
                // Method 3: Match by ticketNumber
                else if let registration = registrations.first(where: { $0.ticketNumber == code }) {
                    matchedRegistration = registration
                }
                // Method 4: Try parsing as JSON (legacy format)
                else if let data = code.data(using: .utf8),
                        let json = try? JSONSerialization.jsonObject(with: data) as? [String: String],
                        let ticketId = json["ticketId"] {
                    matchedRegistration = registrations.first(where: { $0.ticketNumber == ticketId })
                }
                
                guard let registration = matchedRegistration else {
                    await showError(title: "Ticket Not Found", message: "This QR code is not registered for this event.")
                    return
                }
                
                // Check if already checked in
                if registration.hasCheckedIn {
                    await MainActor.run {
                        isProcessing = false
                        alertTitle = "⚠️ Already Checked In"
                        alertMessage = "\(registration.userName) has already been checked in."
                        showAlert = true
                    }
                    return
                }
                
                // Check in the registration
                try await registrationRepository.checkInRegistration(registrationId: registration.id)
                
                await MainActor.run {
                    checkedInCount += 1
                    isProcessing = false
                    alertTitle = "✅ Check-In Successful"
                    alertMessage = "\(registration.userName) has been checked in successfully!"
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
    
    private func loadCounts() async {
        do {
            // Fetch all registrations for this event
            let allRegistrations = try await registrationRepository.fetchEventRegistrations(eventId: event.id)
            
            // Fetch checked-in registrations
            let checkedIn = try await registrationRepository.fetchCheckedInRegistrations(eventId: event.id)
            
            await MainActor.run {
                registeredCount = allRegistrations.count
                checkedInCount = checkedIn.count
            }
        } catch {
            print("Error loading counts: \(error)")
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
    
    func updateUIViewController(_ uiViewController: QRScannerViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    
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
            AudioServicesPlaySystemSound(SystemSoundID(kSystemSoundID_Vibrate))
            delegate?.didScanCode(stringValue)
        }
    }
}
