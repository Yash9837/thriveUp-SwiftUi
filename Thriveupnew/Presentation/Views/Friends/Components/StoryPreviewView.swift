//
//  StoryPreviewView.swift
//  ThriveUp
//
//  "Quirky & Lively" Premium Redesign - EditProfileView & EventRegistrationFormView Style
//

import SwiftUI
import PhotosUI

struct StoryPreviewView: View {
    @State var image: UIImage?
    let currentUser: UserModel?
    let confirmedEvents: [EventModel]
    var onRetake: () -> Void
    var onPost: (UIImage, String?, String?) async -> Void // image, eventId, eventName
    
    @Environment(\.dismiss) var dismiss
    @State private var selectedEventId: String?
    @State private var selectedEventName: String?
    @State private var showEventSheet = false
    @State private var isPosting = false
    @State private var isPosted = false
    @State private var selectedItem: PhotosPickerItem?
    @State private var animateEntry = false
    @State private var isEventExpanded = false
    
    var body: some View {
        ZStack {
            // MARK: - Background
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 32) {
                        
                        // 1. HEADER (CreateEventView Style)
                        headerSection
                            .offset(y: animateEntry ? 0 : -20)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 2. TALL IMAGE PICKER
                        imagePickerSection
                            .offset(y: animateEntry ? 0 : 20)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 3. EVENT TAG (Expanding Black Card)
                        eventSection
                            .offset(y: animateEntry ? 0 : 30)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 4. SHARE BUTTON (Premium Double-Text Style)
                        if image != nil {
                            shareButton
                                .offset(y: animateEntry ? 0 : 40)
                                .opacity(animateEntry ? 1 : 0)
                                .padding(.bottom, 60)
                        }
                    }
                    .padding(.top, 20)
                }
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                animateEntry = true
            }
        }
        .onChange(of: selectedItem) { newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data) {
                    await MainActor.run {
                        self.image = uiImage
                    }
                }
            }
        }
    }
    
    // MARK: - Header Section (EditProfileView Style)
    
    private var headerSection: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: -5) {
                Text("New")
                    .font(.system(size: 20, weight: .black))
                    .foregroundStyle(.secondary)
                    .tracking(2)
                    .opacity(0.8)
                Text("Story")
                    .font(.system(size: 42, weight: .black))
                    .foregroundStyle(
                        LinearGradient(colors: [.primary, .primary.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
            }
            Spacer()
            
            // Round X Close Button
            Button {
                let generator = UIImpactFeedbackGenerator(style: .medium)
                generator.impactOccurred()
                onRetake()
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.red)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
    }
    
    // MARK: - Image Picker Section (Tall Card Style)
    
    private var imagePickerSection: some View {
        PhotosPicker(selection: $selectedItem, matching: .images) {
            GeometryReader { geo in
                ZStack {
                    if let displayImage = image {
                        Image(uiImage: displayImage)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: geo.size.width, height: geo.size.width * 1.2) // Fixed 5:6 aspect ratio
                            .clipped()
                            .overlay(alignment: .bottomTrailing) {
                                Text("CHANGE PHOTO")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(.black.opacity(0.6))
                                    .clipShape(Capsule())
                                    .padding(16)
                            }
                    } else {
                        placeholderView
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 32))
            }
            .aspectRatio(5/6, contentMode: .fit) // Consistent aspect ratio
            .shadow(color: Color.black.opacity(0.1), radius: 15, x: 0, y: 8)
        }
        .padding(.horizontal, 20)
    }
    
    private var placeholderView: some View {
        ZStack {
            Color(uiColor: .systemGray6)
            RoundedRectangle(cornerRadius: 32)
                .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [10]))
                .foregroundStyle(.gray.opacity(0.3))
            
            VStack(spacing: 16) {
                Circle()
                    .fill(Color.white)
                    .frame(width: 80, height: 80)
                    .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
                    .overlay(
                        Image(systemName: "camera.fill")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(.gray)
                    )
                Text("ADD STORY PHOTO")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(.gray)
                    .tracking(1)
            }
        }
        .frame(height: 420)
    }
    
    // MARK: - Event Section (Expanding Black Card Style)
    
    private var eventSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("TAG AN EVENT")
                .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                .padding(.horizontal, 24)
            
            VStack(alignment: .leading, spacing: 0) {
                // Header (Click to Toggle)
                Button {
                    let generator = UIImpactFeedbackGenerator(style: .medium)
                    generator.impactOccurred()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                        isEventExpanded.toggle()
                    }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("SELECTED")
                                .font(.system(size: 10, weight: .heavy))
                                .tracking(1)
                                .foregroundStyle(.white.opacity(0.6))
                            
                            Text(selectedEventName ?? "TAP TO SELECT")
                                .font(.system(size: 18, weight: .black))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                        
                        Spacer()
                        
                        Image(systemName: selectedEventName != nil ? "checkmark.circle.fill" : (isEventExpanded ? "chevron.up.circle.fill" : "chevron.down.circle.fill"))
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(selectedEventName != nil ? .green : .white)
                    }
                    .padding(24)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                
                // Expanded Options
                if isEventExpanded {
                    VStack(spacing: 0) {
                        Divider().background(Color.white.opacity(0.15)).padding(.horizontal, 20)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            // Skip option
                            Button {
                                let generator = UIImpactFeedbackGenerator(style: .light)
                                generator.impactOccurred()
                                selectedEventId = nil
                                selectedEventName = nil
                                withAnimation { isEventExpanded = false }
                            } label: {
                                HStack {
                                    Text("Skip / Just Vibing")
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundStyle(selectedEventId == nil ? .white : .white.opacity(0.7))
                                    Spacer()
                                    if selectedEventId == nil {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(Color.green)
                                    }
                                }
                                .padding(.vertical, 12)
                                .padding(.horizontal, 24)
                            }
                            
                            // Event options
                            ForEach(confirmedEvents, id: \.id) { event in
                                Button {
                                    let generator = UIImpactFeedbackGenerator(style: .light)
                                    generator.impactOccurred()
                                    selectedEventId = event.eventId
                                    selectedEventName = event.title
                                    withAnimation { isEventExpanded = false }
                                } label: {
                                    HStack {
                                        Text(event.title)
                                            .font(.system(size: 16, weight: .medium))
                                            .foregroundStyle(selectedEventId == event.eventId ? .white : .white.opacity(0.7))
                                            .lineLimit(1)
                                        Spacer()
                                        if selectedEventId == event.eventId {
                                            Image(systemName: "checkmark")
                                                .foregroundStyle(Color.green)
                                        }
                                    }
                                    .padding(.vertical, 12)
                                    .padding(.horizontal, 24)
                                }
                            }
                        }
                        .padding(.vertical, 8)
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .background(
                LinearGradient(colors: [Color(white: 0.15), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: Color.black.opacity(0.15), radius: 10, x: 0, y: 5)
        }
        .padding(.horizontal, 20)
    }
    
    // MARK: - Share Button (Premium Double-Text Style)
    
    private var shareButton: some View {
        Button {
            guard !isPosting, let currentImage = image else { return }
            isPosting = true
            let generator = UIImpactFeedbackGenerator(style: .heavy)
            generator.impactOccurred()
            
            Task {
                await onPost(currentImage, selectedEventId, selectedEventName)
                await MainActor.run {
                    isPosting = false
                    isPosted = true
                }
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                await MainActor.run { dismiss() }
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(isPosted ? "SHARED!" : (isPosting ? "SHARING..." : "READY?"))
                        .font(.system(size: 14, weight: .heavy))
                        .tracking(1)
                        .foregroundStyle(.white.opacity(0.8))
                    
                    Text(isPosted ? "Story Live 🎉" : (isPosting ? "Working magic..." : "Share Story"))
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                }
                Spacer()
                if isPosting {
                    ProgressView()
                        .tint(.white)
                        .padding(12)
                        .background(Color.white.opacity(0.2))
                        .clipShape(Circle())
                } else if isPosted {
                    Image(systemName: "checkmark")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(12)
                        .background(Color.green)
                        .clipShape(Circle())
                } else {
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 44, height: 44)
                        .background(Color.white)
                        .clipShape(Circle())
                }
            }
            .padding(24)
            .background(
                LinearGradient(colors: isPosted ? [.green, .mint] : [.thriveOrange, .thriveOrange.opacity(0.9)], 
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 32))
            .shadow(color: isPosted ? .green.opacity(0.3) : Color.thriveOrange.opacity(0.3), radius: 20, x: 0, y: 10)
        }
        .padding(.horizontal, 20)
        .disabled(isPosting || isPosted)
    }
}
