//
//  CreateEventView.swift
//  ThriveUp
//
//  "Quirky & Lively" Premium Redesign
//  - Expanding Black Card Category
//  - Visual Date/Time Cards (Black Text + Premium Sheets)
//  - Map Snapshot & Picker (Top Search, Auto-Suggest, Right Dismiss, DARK MODE)
//  - Clean Speaker Rows & Custom Add Sheet
//

import SwiftUI
import PhotosUI
import MapKit
import FirebaseStorage

struct CreateEventView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var eventRepository = EventRepository()
    @StateObject private var chatRepository = ChatRepository()
    @Environment(\.dismiss) var dismiss
    
    var eventToEdit: EventModel?
    
    // Form Inputs
    @State private var title = ""
    @State private var description = ""
    @State private var category = "Networking"
    @State private var date = Date()
    @State private var time = Date()
    @State private var deadlineDate = Date()
    @State private var location = ""
    @State private var locationDetails = ""
    @State private var latitude: Double?
    @State private var longitude: Double?
    @State private var selectedTags: Set<String> = []
    
    // UI State for Custom Pickers
    @State private var isCategoryExpanded = false
    
    // Media & Map
    @State private var selectedImage: UIImage?
    @State private var showImagePicker = false
    @State private var imageURL = ""
    @State private var isUploadingImage = false
    @State private var showMapPicker = false
    
    // Date/Time Sheets
    @State private var showDatePicker = false
    @State private var showTimePicker = false
    
    // Speakers & Audience
    @State private var speakers: [SpeakerInput] = []
    @State private var showAddSpeaker = false
    @State private var selectedCollegeIds: Set<String> = []
    
    // UI/Animation State
    @State private var isPublishing = false
    @State private var showSuccess = false
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var animateEntry = false
    @State private var isBreathing = false
    
    // Constants
    let availableTags = ["Tech", "Innovation", "Workshop", "Conference", "Meetup", "Seminar", "Competition", "Festival", "Social"]
    let topColleges: [(name: String, id: String)] = [
        ("SRM Institute of Science and Technology", "srmist"),
        ("VIT University", "vit"),
        ("BITS Pilani", "bitspilani"),
        ("Manipal Institute of Technology", "manipal"),
        ("Amity University", "amity"),
        ("All Colleges", "all")
    ]
    
    var body: some View {
        ZStack {
            // MARK: background
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 32) {
                        
                        // 1. HEADER (Custom)
                        headerSection
                            .offset(y: animateEntry ? 0 : -20)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 2. TALL POSTER PICKER
                        imagePickerSection
                            .offset(y: animateEntry ? 0 : 20)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 3. ESSENTIALS (Title & Desc)
                        essentialsSection
                            .offset(y: animateEntry ? 0 : 30)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 4. CATEGORY (Expanding Black Card)
                        categorySection
                            .offset(y: animateEntry ? 0 : 40)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 5. SCHEDULE (Visual Cards - BLACK TEXT)
                        scheduleSection
                            .offset(y: animateEntry ? 0 : 50)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 6. LOCATION (Map Snapshot Card)
                        locationSection
                            .offset(y: animateEntry ? 0 : 60)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 7. EXTRAS (List Speakers & Audience)
                        extrasSection
                            .offset(y: animateEntry ? 0 : 70)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 8. PUBLISH BUTTON
                        publishButton
                            .offset(y: animateEntry ? 0 : 80)
                            .opacity(animateEntry ? 1 : 0)
                            .padding(.bottom, 60)
                    }
                    .padding(.top, 20)
                }
            }
        }
        .onAppear {
            if let event = eventToEdit {
                populateForm(with: event)
            }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                animateEntry = true
            }
            isBreathing = true
        }
        // MARK: Sheets & Alerts
        .sheet(isPresented: $showImagePicker) { ImagePicker(image: $selectedImage) }
        .sheet(isPresented: $showMapPicker) { MapLocationPicker(location: $location, latitude: $latitude, longitude: $longitude) }
        .sheet(isPresented: $showAddSpeaker) { AddSpeakerView(speakers: $speakers) }
        
        // Date & Time Sheets (PREMIUM STYLING)
        .sheet(isPresented: $showDatePicker) {
            ZStack {
                Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
                VStack(spacing: 20) {
                    Text("Select Date")
                        .font(.headline)
                        .padding(.top, 20)
                    
                    DatePicker("Select Date", selection: $date, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .padding()
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                    
                    Button {
                        showDatePicker = false
                    } label: {
                        Text("Confirm Date")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.black)
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 20)
                }
                .presentationDetents([.medium])
            }
        }
        .sheet(isPresented: $showTimePicker) {
            ZStack {
                Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
                VStack(spacing: 20) {
                     Text("Select Start Time")
                        .font(.headline)
                        .padding(.top, 20)
                    
                    DatePicker("Select Time", selection: $time, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .padding()
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                    
                    Button {
                        showTimePicker = false
                    } label: {
                        Text("Confirm Time")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.black)
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 20)
                }
                .presentationDetents([.height(350)])
            }
        }
        
        .alert("Success!", isPresented: $showSuccess) {
            Button("Done") { clearForm(); dismiss() }
        } message: { Text(eventToEdit != nil ? "Event updated successfully! ✨" : "Your event is live! 🚀") }
        .alert("Error", isPresented: $showError) {} message: { Text(errorMessage) }
    }
    
    // MARK: - COMPONENTS
    
    private var headerSection: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: -5) {
                Text(eventToEdit != nil ? "Edit" : "Craft")
                    .font(.system(size: 20, weight: .black))
                    .foregroundStyle(.secondary)
                    .tracking(2)
                    .opacity(0.8)
                Text("Your Event")
                    .font(.system(size: 42, weight: .black))
                    .foregroundStyle(
                        LinearGradient(colors: [.primary, .primary.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
            }
            Spacer()
            
            // Red Reset Button (Hide when editing for safety, or keep but warn. Hiding is safer)
            if eventToEdit == nil {
                Button {
                    let generator = UIImpactFeedbackGenerator(style: .medium)
                    generator.impactOccurred()
                    withAnimation { clearForm() }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 14, weight: .bold))
                        Text("RESET")
                            .font(.system(size: 14, weight: .heavy))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.red)
                    .clipShape(Capsule())
                    .shadow(color: .red.opacity(0.4), radius: 8, x: 0, y: 4)
                }
            } else {
                 Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(.gray.opacity(0.5))
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
    }
    
    private var imagePickerSection: some View {
        Button {
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
            showImagePicker = true
        } label: {
            ZStack {
                if let image = selectedImage {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: UIScreen.main.bounds.width - 40, height: 380)
                        .clipped()
                        .overlay(alignment: .bottomTrailing) {
                            Text("CHANGE COVER")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(.black.opacity(0.6))
                                .clipShape(Capsule())
                                .padding(16)
                        }
                } else if !imageURL.isEmpty, let url = URL(string: imageURL) {
                     // Show existing image in edit mode
                     AsyncImage(url: url) { image in
                        image.resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: UIScreen.main.bounds.width - 40, height: 380)
                            .clipped()
                    } placeholder: {
                        ProgressView()
                    }
                    .overlay(alignment: .bottomTrailing) {
                        Text("CHANGE COVER")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.black.opacity(0.6))
                            .clipShape(Capsule())
                            .padding(16)
                    }
                } else {
                    ZStack {
                        Color(uiColor: .systemGroupedBackground) // Was systemGray6 but changed for better contrast
                        RoundedRectangle(cornerRadius: 32)
                            .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [10]))
                            .foregroundStyle(.gray.opacity(0.3))
                        
                        VStack(spacing: 16) {
                            Circle()
                                .fill(Color.white)
                                .frame(width: 80, height: 80)
                                .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
                                .overlay(
                                    Image(systemName: "plus")
                                        .font(.system(size: 30, weight: .bold))
                                        .foregroundStyle(.gray)
                                )
                            Text("ADD EVENT POSTER")
                                .font(.system(size: 14, weight: .heavy))
                                .foregroundStyle(.gray)
                                .tracking(1)
                        }
                    }
                    .frame(height: 380)
                }
                if isUploadingImage {
                    ZStack {
                        Color.black.opacity(0.5)
                        ProgressView().tint(.white)
                    }
                }
            }
            .frame(height: 380)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 32))
            .shadow(color: Color.black.opacity(0.1), radius: 15, x: 0, y: 8)
        }
        .padding(.horizontal, 20)
    }
    
    private var essentialsSection: some View {
        VStack(spacing: 24) {
             VStack(alignment: .leading, spacing: 8) {
                TextField("Event Name", text: $title)
                    .font(.system(size: 36, weight: .black))
                    .kerning(-1)
                    .submitLabel(.next)
                    .tint(.primary)
                
                Rectangle()
                    .fill(title.isEmpty ? Color.gray.opacity(0.2) : Color.primary)
                    .frame(height: 4)
            }
            .padding(.horizontal, 8)
            
            VStack(alignment: .leading, spacing: 12) {
                Text("ABOUT")
                    .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                    .padding(.leading, 8)
                
                ZStack(alignment: .topLeading) {
                    if description.isEmpty {
                        Text("What's the vibe? Who's invited? Tell us everything...")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(.gray.opacity(0.5))
                            .padding(.top, 16)
                            .padding(.leading, 20)
                    }
                    TextEditor(text: $description)
                        .font(.system(size: 18, weight: .medium))
                        .frame(minHeight: 120)
                        .scrollContentBackground(.hidden)
                        .padding(12)
                }
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .shadow(color: Color.black.opacity(0.03), radius: 10, x: 0, y: 5)
            }
        }
        .padding(.horizontal, 20)
    }
    
    // MARK: - 4. CATEGORY (Expanding Black Card)
    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("CATEGORY")
                .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                .padding(.horizontal, 24)
            
            VStack(alignment: .leading, spacing: 0) {
                // Header (Click to Toggle)
                Button {
                    let generator = UIImpactFeedbackGenerator(style: .medium)
                    generator.impactOccurred()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                        isCategoryExpanded.toggle()
                    }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("SELECTED CATEGORY")
                                .font(.system(size: 10, weight: .heavy))
                                .tracking(1)
                                .foregroundStyle(.white.opacity(0.6))
                            
                            Text(category.uppercased())
                                .font(.system(size: 20, weight: .black))
                                .foregroundStyle(.white)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.down.circle.fill")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.white)
                            .rotationEffect(.degrees(isCategoryExpanded ? 180 : 0))
                    }
                    .padding(24)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                
                // Expanded Category List
                if isCategoryExpanded {
                    VStack(spacing: 0) {
                        Divider().background(Color.white.opacity(0.15)).padding(.horizontal, 20)
                        
                        ScrollView {
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(AppConstants.eventCategories, id: \.self) { cat in
                                    Button {
                                        let generator = UIImpactFeedbackGenerator(style: .light)
                                        generator.impactOccurred()
                                        category = cat
                                        withAnimation { isCategoryExpanded = false }
                                    } label: {
                                        HStack {
                                            Text(cat)
                                                .font(.system(size: 16, weight: .medium))
                                                .foregroundStyle(category == cat ? .white : .white.opacity(0.7))
                                            Spacer()
                                            if category == cat {
                                                Image(systemName: "checkmark")
                                                    .foregroundStyle(Color.green)
                                            }
                                        }
                                        .padding(.vertical, 8)
                                    }
                                }
                            }
                            .padding(20)
                        }
                        .frame(maxHeight: 220)
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .background(
                LinearGradient(colors: [Color(white: 0.15), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .shadow(color: Color.black.opacity(0.2), radius: 12, x: 0, y: 6)
            .padding(.horizontal, 20)
        }
    }
    
    // MARK: - 5. SCHEDULE (Visual Cards - BLACK TEXT)
    private var scheduleSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("WHEN")
                .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                .padding(.horizontal, 24)
            
            HStack(spacing: 12) {
                // DATE CARD BUTTON
                Button {
                    showDatePicker = true
                } label: {
                    ZStack {
                        Color.white
                        VStack(spacing: 4) {
                            Text(date.formatted(.dateTime.month()))
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.red) // Keep accent
                                .textCase(.uppercase)
                            
                            Text(date.formatted(.dateTime.day()))
                                .font(.system(size: 32, weight: .black))
                                .foregroundStyle(.black) // BLACK TEXT
                            
                            Text(date.formatted(.dateTime.weekday()))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(height: 100)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
                }
                
                // TIME CARD BUTTON
                Button {
                    showTimePicker = true
                } label: {
                    ZStack {
                        Color.white
                        VStack(spacing: 4) {
                            Image(systemName: "clock.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(.thriveOrange)
                            
                            Text(time.formatted(.dateTime.hour().minute()))
                                .font(.system(size: 24, weight: .black))
                                .foregroundStyle(.black) // BLACK TEXT
                            
                            Text("Start Time")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(height: 100)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
                }
            }
            .padding(.horizontal, 20)
        }
    }
    
    // MARK: - 6. LOCATION (Map Snapshot Card)
    private var locationSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("WHERE")
                .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                .padding(.horizontal, 24)
            
            Button {
                showMapPicker = true
            } label: {
                ZStack(alignment: .bottomLeading) {
                    // Map Preview (Static or Abstract)
                    Map(coordinateRegion: .constant(MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: latitude ?? 37.7749, longitude: longitude ?? -122.4194), span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05))), interactionModes: [])
                        .disabled(true) // Static preview
                        .overlay(Color.black.opacity(0.1)) // Slight dim
                    
                    // Glassmorphism Overlay
                    HStack {
                        Image(systemName: "mappin.circle.fill")
                            .font(.title)
                            .foregroundStyle(.red)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(location.isEmpty ? "Pin Location" : location)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            
                            if !location.isEmpty {
                                Text("Tap to change")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(.secondary)
                    }
                    .padding(16)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(12)
                }
                .frame(height: 180) // Taller Map Card
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
            }
            .padding(.horizontal, 20)
        }
    }
    
    // MARK: - 7. EXTRAS (List Speakers & Audience)
    private var extrasSection: some View {
        VStack(spacing: 24) {
            // SPEAKERS LIST
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("SPEAKERS")
                        .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                    Spacer()
                }
                .padding(.horizontal, 24)
                
                VStack(spacing: 12) {
                    ForEach(speakers) { speaker in
                        HStack(spacing: 12) {
                            AsyncImage(url: URL(string: speaker.imageURL)) { img in
                                img.resizable().aspectRatio(contentMode: .fill)
                            } placeholder: {
                                Color(.systemGray5)
                            }
                            .frame(width: 48, height: 48)
                            .clipShape(Circle())
                            
                            Text(speaker.name)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.primary)
                            
                            Spacer()
                            
                            Button {
                                if let idx = speakers.firstIndex(where: { $0.id == speaker.id }) {
                                    speakers.remove(at: idx)
                                }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.gray.opacity(0.5))
                            }
                        }
                        .padding(12)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                    }
                    
                    // Add Speaker Row Button
                    Button {
                        showAddSpeaker = true
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.blue)
                            Text("Add a Guest Speaker")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.blue)
                            Spacer()
                        }
                        .padding(16)
                        .background(Color.blue.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(Color.blue.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [5]))
                        )
                    }
                }
                .padding(.horizontal, 20)
            }

            // AUDIENCE
            VStack(alignment: .leading, spacing: 12) {
                 Text("AUDIENCE")
                    .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                    .padding(.horizontal, 24)
                
                FlowLayout(spacing: 10) {
                    ForEach(topColleges, id: \.id) { college in
                        let isSelected = selectedCollegeIds.contains(college.id)
                        Button {
                            toggleCollege(college.id)
                        } label: {
                            Text(college.name)
                                .font(.system(size: 14, weight: .bold))
                                .padding(.horizontal, 20)
                                .padding(.vertical, 12)
                                .background(isSelected ? Color.black : Color.white)
                                .foregroundStyle(isSelected ? .white : .primary)
                                .clipShape(Capsule())
                                .overlay(Capsule().strokeBorder(Color.black.opacity(0.05), lineWidth: 1))
                                .shadow(color: isSelected ? Color.black.opacity(0.2) : Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                        }
                    }
                }
                .padding(.horizontal, 20)
            }
        }
    }
    
    // Sticky Bottom Button
    private var publishButton: some View {
        Button {
            let generator = UIImpactFeedbackGenerator(style: .heavy)
            generator.impactOccurred()
            publishEvent()
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(isPublishing ? (eventToEdit != nil ? "Updating..." : "Publishing...") : (eventToEdit != nil ? "Ready?" : "Ready?"))
                        .font(.system(size: 14, weight: .heavy))
                        .tracking(1)
                        .foregroundStyle(.white.opacity(0.8))
                    
                    Text(isPublishing ? "Working magic..." : (eventToEdit != nil ? "Update Event" : "Publish Event"))
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                }
                Spacer()
                if isPublishing {
                    ProgressView().tint(.white).padding(12).background(Color.white.opacity(0.2)).clipShape(Circle())
                } else {
                    Image(systemName: eventToEdit != nil ? "pencil" : "arrow.up.right")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(12)
                        .background(Color.white.opacity(0.2))
                        .clipShape(Circle())
                        .rotationEffect(.degrees(isBreathing ? 5 : 0))
                }
            }
            .padding(24)
            .background(Color.black)
            .clipShape(RoundedRectangle(cornerRadius: 32))
            .shadow(color: Color.black.opacity(0.25), radius: 20, x: 0, y: 10)
            .scaleEffect(isBreathing ? 1.01 : 1.0)
        }
        .padding(.horizontal, 20)
        .disabled(!isFormValid || isPublishing)
        .opacity((!isFormValid || isPublishing) ? 0.8 : 1)
        .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: isBreathing)
    }
    
    // MARK: - LOGIC
    private var isFormValid: Bool {
        !title.isEmpty && !description.isEmpty && !location.isEmpty &&
        (selectedImage != nil || !imageURL.isEmpty) && latitude != nil && !selectedCollegeIds.isEmpty
    }
    
    private func toggleCollege(_ id: String) {
        if id == "all" {
            if selectedCollegeIds.contains("all") { selectedCollegeIds.remove("all") }
            else { selectedCollegeIds.removeAll(); selectedCollegeIds.insert("all") }
        } else {
            selectedCollegeIds.remove("all")
            if selectedCollegeIds.contains(id) { selectedCollegeIds.remove(id) }
            else { selectedCollegeIds.insert(id) }
        }
    }
    
    private func populateForm(with event: EventModel) {
        title = event.title
        description = event.description ?? ""
        category = event.category
        location = event.location
        locationDetails = event.locationDetails
        latitude = event.latitude
        longitude = event.longitude
        imageURL = event.imageName
        selectedCollegeIds = Set(event.collegeId)
        selectedTags = Set(event.tags)
        
        // Parse dates
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "d MMM yyyy"
        if let d = dateFormatter.date(from: event.date) { date = d }
        
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm"
        if let t = timeFormatter.date(from: event.time) { time = t }
        
        speakers = event.speakers.map { SpeakerInput(name: $0.name, imageURL: $0.imageURL) }
    }
    
    private func publishEvent() {
        guard let userId = authViewModel.currentUser?.id,
              let organizerName = authViewModel.currentUser?.name else {
            errorMessage = "User not authenticated"
            showError = true
            return
        }
        isPublishing = true
        Task {
            do {
                // Upload Image only if New Image Selected
                if let image = selectedImage,
                   let imageData = image.jpegData(compressionQuality: 0.8) {
                    isUploadingImage = true
                    imageURL = try await uploadEventImage(userId: userId, imageData: imageData)
                    isUploadingImage = false
                }
                
                let dateFormatter = DateFormatter()
                dateFormatter.dateFormat = "d MMM yyyy"
                let dateString = dateFormatter.string(from: date)
                
                let timeFormatter = DateFormatter()
                timeFormatter.dateFormat = "HH:mm"
                let timeString = timeFormatter.string(from: time)
                
                let speakerModels = speakers.map { Speaker(name: $0.name, imageURL: $0.imageURL) }
                
                let event = EventModel(
                    eventId: eventToEdit?.eventId ?? UUID().uuidString, // Keep ID if editing
                    title: title,
                    category: category,
                    attendanceCount: eventToEdit?.attendanceCount ?? 0,
                    organizerName: organizerName,
                    date: dateString,
                    time: timeString,
                    location: location,
                    locationDetails: locationDetails,
                    imageName: imageURL,
                    speakers: speakerModels,
                    userId: userId,
                    organizerUid: userId,
                    description: description,
                    latitude: latitude,
                    longitude: longitude,
                    tags: Array(selectedTags),
                    collegeId: Array(selectedCollegeIds),
                    deadlineDate: deadlineDate,
                    createdAt: eventToEdit?.createdAt ?? Date(),
                    updatedAt: Date(),
                    status: eventToEdit?.status ?? "inprocess"
                )
                
                if eventToEdit != nil {
                     print("📝 Updating event: \(event.title)")
                     try await eventRepository.updateEvent(event)
                     print("✅ Event updated")
                } else {
                    print("📝 Creating event: \(event.title)")
                    let eventId = try await eventRepository.createEvent(event)
                    print("✅ Event created with ID: \(eventId)")
                    
                    // Create associated Group Chat
                    print("💬 Creating event group chat...")
                    try await chatRepository.createGroupChat(
                        creatorId: userId,
                        participantIds: [], // Start with just the organizer
                        groupName: title,
                        groupImage: imageURL, // Pass event image as group avatar
                        eventId: eventId,
                        purposeTag: "Event Coordination"
                    )
                    print("✅ Event group chat created")
                }
                
                await MainActor.run {
                    isPublishing = false
                    showSuccess = true
                }
            } catch {
                print("❌ Error publishing/updating event: \(error.localizedDescription)")
                await MainActor.run {
                    isPublishing = false
                    errorMessage = error.localizedDescription
                    showError = true
                }
            }
        }
    }
    
    private func uploadEventImage(userId: String, imageData: Data) async throws -> String {
        let storage = Storage.storage()
        let timestamp = Int(Date().timeIntervalSince1970 * 1000)
        let filename = "\(userId)_\(timestamp)_event_image.jpg"
        let storageRef = storage.reference().child("event_images/\(filename)")
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        _ = try await storageRef.putDataAsync(imageData, metadata: metadata)
        return try await storageRef.downloadURL().absoluteString
    }
    
    private func clearForm() {
        title = ""; description = ""; category = "Networking"
        date = Date(); time = Date(); deadlineDate = Date()
        location = ""; locationDetails = ""; latitude = nil; longitude = nil
        selectedTags = []; selectedCollegeIds = []; selectedImage = nil
        isCategoryExpanded = false
        imageURL = ""; speakers = []
    }
}

// MARK: - APPLE STYLE MAP PICKER (Refined Layout & Auto-Search & Dark Mode)
struct MapLocationPicker: View {
    @Binding var location: String
    @Binding var latitude: Double?
    @Binding var longitude: Double?
    @Environment(\.dismiss) var dismiss
    
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 28.6139, longitude: 77.209),
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )
    @State private var selectedCoordinate: CLLocationCoordinate2D?
    @State private var searchText = ""
    @State private var searchResults: [MKMapItem] = []
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                // Full Screen Map
                Map(coordinateRegion: $region, showsUserLocation: true, annotationItems: selectedCoordinate != nil ? [MapPin(coordinate: selectedCoordinate!)] : []) { pin in
                    MapMarker(coordinate: pin.coordinate, tint: .red)
                }
                .ignoresSafeArea()
                .onTapGesture {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                } 
                
                // Top Floating Bar (Search + Dismiss)
                VStack(spacing: 0) {
                    HStack(spacing: 12) {
                        // Search Field (DARK THEME)
                        HStack {
                            Image(systemName: "magnifyingglass")
                                .foregroundStyle(.white.opacity(0.7))
                            
                            TextField("", text: $searchText, prompt: Text("Search venues...").foregroundColor(.gray))
                                .foregroundStyle(.white)
                                .accentColor(.white)
                                .onChange(of: searchText) { newValue in
                                    // Auto-search (Simple Debounce)
                                    Task {
                                        try? await Task.sleep(nanoseconds: 300_000_000) // 0.3s
                                        if searchText == newValue {
                                            performSearch(query: newValue)
                                        }
                                    }
                                }
                            
                            if !searchText.isEmpty {
                                Button { searchText = ""; searchResults = [] } label: {
                                    Image(systemName: "xmark.circle.fill").foregroundStyle(.white.opacity(0.7))
                                }
                            }
                        }
                        .padding(12)
                        .background(Color.black) // PREMIUM BLACK
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .shadow(color: .black.opacity(0.3), radius: 8, x: 0, y: 4)
                        
                        // Dismiss Button (Right Side)
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 32))
                                .foregroundStyle(.white, .black.opacity(0.8))
                                .shadow(radius: 5)
                        }
                    }
                    .padding(.top, 60)
                    .padding(.horizontal, 16)
                    
                    // Search Results List (DARK THEME)
                    if !searchResults.isEmpty {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 0) {
                                ForEach(searchResults, id: \.self) { item in
                                    Button {
                                        selectLocation(item)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 8) {
                                            Text(item.name ?? "Unknown")
                                                .font(.system(size: 16, weight: .semibold))
                                                .foregroundStyle(.white) // WHITE TEXT
                                            if let title = item.placemark.title, !title.isEmpty {
                                                Text(title)
                                                    .font(.caption)
                                                    .foregroundStyle(.gray) // GRAY SUBTITLE
                                            }
                                            Divider().background(Color.white.opacity(0.2))
                                        }
                                        .padding(.horizontal, 16)
                                        .padding(.top, 12)
                                    }
                                }
                            }
                            .padding(.bottom, 12)
                        }
                        .background(Color.black) // PREMIUM BLACK BACKGROUND
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .frame(maxHeight: 300)
                        .padding(.horizontal, 16)
                        .padding(.top, 10)
                        .shadow(color: .black.opacity(0.3), radius: 10)
                    }
                }
                
                // Bottom Confirm Button
                if selectedCoordinate != nil {
                    VStack {
                        Spacer()
                        Button {
                            confirmSelection()
                        } label: {
                            Text("Use This Location")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(.black) // Black text on white/bright button? Or keep standard?
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.white) // Use White button for contrast against map? Or keep Blue?
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .shadow(radius: 5)
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
            .navigationBarHidden(true)
        }
    }
    
    func performSearch(query: String) {
        guard !query.isEmpty else { return }
        let req = MKLocalSearch.Request()
        req.naturalLanguageQuery = query
        req.region = region
        let search = MKLocalSearch(request: req)
        search.start { resp, _ in
            if let items = resp?.mapItems {
                DispatchQueue.main.async {
                    self.searchResults = items
                }
            }
        }
    }
    
    func selectLocation(_ item: MKMapItem) {
        selectedCoordinate = item.placemark.coordinate
        region.center = item.placemark.coordinate
        location = item.name ?? searchText
        searchResults = []
        searchText = item.name ?? ""
        // Hide keyboard
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
    
    func confirmSelection() {
        if let c = selectedCoordinate { latitude = c.latitude; longitude = c.longitude; dismiss() }
    }
}

// ... AddSpeakerView & Pin struct
struct AddSpeakerView: View {
    @Binding var speakers: [SpeakerInput]
    @Environment(\.dismiss) var dismiss
    @State private var name = ""
    @State private var image: UIImage?
    @State private var showPicker = false
    
    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
            
            VStack(spacing: 32) {
                // Header
                HStack {
                    Spacer()
                    Text("Add Speaker")
                        .font(.headline)
                    Spacer()
                }
                .overlay(alignment: .trailing) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
                
                // Photo Picker
                Button { showPicker = true } label: {
                    ZStack {
                        if let image = image {
                            Image(uiImage: image).resizable().scaledToFill()
                                .frame(width: 120, height: 120).clipShape(Circle())
                                .overlay(Circle().stroke(Color.white, lineWidth: 4))
                                .shadow(radius: 5)
                        } else {
                            Circle().fill(Color.gray.opacity(0.1))
                                .frame(width: 120, height: 120)
                                .overlay(Image(systemName: "camera.fill").font(.title).foregroundStyle(.blue))
                        }
                    }
                }
                
                // Name Field
                VStack(alignment: .leading, spacing: 8) {
                    Text("NAME").font(.caption.bold()).foregroundStyle(.secondary)
                    TextField("Speaker Name", text: $name)
                        .font(.title3.bold())
                        .padding()
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal)
                
                Spacer()
                
                // Save Button
                Button {
                    speakers.append(SpeakerInput(name: name, imageURL: "https://via.placeholder.com/150")); dismiss()
                } label: {
                    Text("Add to Lineup")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(name.isEmpty ? Color.gray : Color.blue)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .disabled(name.isEmpty)
                .padding()
            }
        }
        .sheet(isPresented: $showPicker) { ImagePicker(image: $image) }
    }
}
struct SpeakerInput: Identifiable { let id = UUID(); var name: String; var imageURL: String }
struct MapPin: Identifiable { let id = UUID(); let coordinate: CLLocationCoordinate2D }
