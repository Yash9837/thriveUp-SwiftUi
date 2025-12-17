//
//  CreateEventView.swift
//  ThriveUp
//
//  Created on 12/13/25.
//

import SwiftUI
import PhotosUI
import MapKit
import FirebaseStorage

struct CreateEventView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var eventRepository = EventRepository()
    @Environment(\.dismiss) var dismiss
    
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
    @State private var customTag = ""
    @State private var selectedImage: UIImage?
    @State private var showImagePicker = false
    @State private var imageURL = ""
    @State private var isUploadingImage = false
    
    // Speakers
    @State private var speakers: [SpeakerInput] = []
    @State private var showAddSpeaker = false
    
    // Colleges
    @State private var selectedCollegeIds: Set<String> = []
    
    // Map
    @State private var showMapPicker = false
    
    @State private var isPublishing = false
    @State private var showSuccess = false
    @State private var showError = false
    @State private var errorMessage = ""
    
    let availableTags = ["Tech", "Innovation", "Workshop", "Conference", "Meetup", "Seminar", "Competition", "Festival", "Social"]
    
    // Top colleges with their IDs
    let topColleges: [(name: String, id: String)] = [
        ("SRM Institute of Science and Technology", "srmist"),
        ("VIT University", "vit"),
        ("BITS Pilani", "bitspilani"),
        ("Manipal Institute of Technology", "manipal"),
        ("Amity University", "amity"),
        ("Lovely Professional University", "lpu"),
        ("IIT Delhi", "iitdelhi"),
        ("IIT Bombay", "iitbombay"),
        ("NIT Trichy", "nittrichy"),
        ("IIIT Hyderabad", "iiithyderabad"),
        ("All Colleges", "all")
    ]
    
    var body: some View {
        NavigationStack {
            Form {
                // Basic Info Section
                Section("Event Details") {
                    TextField("Event Title", text: $title)
                    
                    Picker("Category", selection: $category) {
                        ForEach(AppConstants.eventCategories, id: \.self) { category in
                            Text(category).tag(category)
                        }
                    }
                    
                    ZStack(alignment: .topLeading) {
                        if description.isEmpty {
                            Text("Event Description")
                                .foregroundColor(.secondary)
                                .padding(.top, 8)
                                .padding(.leading, 4)
                        }
                        TextEditor(text: $description)
                            .frame(minHeight: 100)
                    }
                }
                
                // Date & Time Section
                Section("Schedule") {
                    DatePicker("Event Date", selection: $date, displayedComponents: .date)
                    DatePicker("Event Time", selection: $time, displayedComponents: .hourAndMinute)
                    DatePicker("Registration Deadline", selection: $deadlineDate, in: ...date, displayedComponents: [.date, .hourAndMinute])
                }
                
                // Location Section
                Section("Location") {
                    TextField("Venue/Location", text: $location)
                    TextField("Additional Details (Optional)", text: $locationDetails)
                    
                    Button {
                        showMapPicker = true
                    } label: {
                        HStack {
                            Image(systemName: "map.fill")
                            if let lat = latitude, let lon = longitude {
                                Text("Location Pinned (\(lat, specifier: "%.4f"), \(lon, specifier: "%.4f"))")
                            } else {
                                Text("Pin Location on Map")
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                // Image Section
                Section("Event Image") {
                    Button {
                        showImagePicker = true
                    } label: {
                        HStack {
                            Image(systemName: "photo.fill")
                            Text(selectedImage != nil ? "Change Image" : "Upload Image")
                            Spacer()
                            if isUploadingImage {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isUploadingImage)
                    
                    if let image = selectedImage {
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(height: 200)
                            .clipped()
                            .cornerRadius(12)
                        
                        Button("Remove Image", role: .destructive) {
                            selectedImage = nil
                            imageURL = ""
                        }
                    }
                }
                
                // Speakers Section
                Section("Speakers") {
                    ForEach(speakers) { speaker in
                        HStack(spacing: 12) {
                            // Speaker image preview
                            AsyncImage(url: URL(string: speaker.imageURL)) { phase in
                                switch phase {
                                case .success(let image):
                                    image
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: 50, height: 50)
                                        .clipShape(Circle())
                                case .failure, .empty:
                                    Circle()
                                        .fill(Color(.systemGray5))
                                        .frame(width: 50, height: 50)
                                        .overlay(
                                            Image(systemName: "person.fill")
                                                .foregroundColor(.secondary)
                                        )
                                @unknown default:
                                    EmptyView()
                                }
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(speaker.name)
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                Text("Speaker")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            Button {
                                if let index = speakers.firstIndex(where: { $0.id == speaker.id }) {
                                    speakers.remove(at: index)
                                }
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundColor(.red)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    
                    Button {
                        showAddSpeaker = true
                    } label: {
                        Label("Add Speaker", systemImage: "person.badge.plus")
                    }
                }
                
                // Eligible Colleges Section
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Select which colleges can register")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        FlowLayout(spacing: 8) {
                            ForEach(topColleges, id: \.id) { college in
                                CollegeChip(
                                    name: college.name,
                                    isSelected: selectedCollegeIds.contains(college.id),
                                    action: {
                                        if college.id == "all" {
                                            // If "All Colleges" is selected, clear others and select all
                                            if selectedCollegeIds.contains("all") {
                                                selectedCollegeIds.remove("all")
                                            } else {
                                                selectedCollegeIds.removeAll()
                                                selectedCollegeIds.insert("all")
                                            }
                                        } else {
                                            // If any specific college is selected, remove "all"
                                            selectedCollegeIds.remove("all")
                                            if selectedCollegeIds.contains(college.id) {
                                                selectedCollegeIds.remove(college.id)
                                            } else {
                                                selectedCollegeIds.insert(college.id)
                                            }
                                        }
                                    }
                                )
                            }
                        }
                        
                        if selectedCollegeIds.isEmpty {
                            Text("⚠️ Please select at least one college")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                    }
                } header: {
                    Text("Eligible Colleges")
                }
                
                // Tags Section
                Section("Tags") {
                    FlowLayout(spacing: 8) {
                        ForEach(availableTags, id: \.self) { tag in
                            TagChip(
                                tag: tag,
                                isSelected: selectedTags.contains(tag),
                                action: {
                                    if selectedTags.contains(tag) {
                                        selectedTags.remove(tag)
                                    } else {
                                        selectedTags.insert(tag)
                                    }
                                }
                            )
                        }
                    }
                    
                    HStack {
                        TextField("Add custom tag", text: $customTag)
                        Button("Add") {
                            if !customTag.isEmpty {
                                selectedTags.insert(customTag)
                                customTag = ""
                            }
                        }
                        .disabled(customTag.isEmpty)
                    }
                }
            }
            .navigationTitle("Create Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        publishEvent()
                    } label: {
                        if isPublishing {
                            ProgressView()
                        } else {
                            Text("Publish")
                                .fontWeight(.semibold)
                        }
                    }
                    .disabled(!isFormValid || isPublishing)
                }
            }
            .alert("Success!", isPresented: $showSuccess) {
                Button("OK") {
                    clearForm()
                }
            } message: {
                Text("Your event has been published successfully!")
            }
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
            .sheet(isPresented: $showImagePicker) {
                ImagePicker(image: $selectedImage)
            }
            .sheet(isPresented: $showMapPicker) {
                MapLocationPicker(
                    location: $location,
                    latitude: $latitude,
                    longitude: $longitude
                )
            }
            .sheet(isPresented: $showAddSpeaker) {
                AddSpeakerView(speakers: $speakers)
            }
        }
    }
    
    private var isFormValid: Bool {
        !title.isEmpty &&
        !description.isEmpty &&
        !location.isEmpty &&
        selectedImage != nil &&
        latitude != nil &&
        longitude != nil &&
        !selectedCollegeIds.isEmpty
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
                // Upload event image to Storage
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
                
                // Convert speakers input to Speaker models
                let speakerModels = speakers.map { speakerInput in
                    Speaker(name: speakerInput.name, imageURL: speakerInput.imageURL)
                }
                
                let event = EventModel(
                    eventId: UUID().uuidString,
                    title: title,
                    category: category,
                    attendanceCount: 0,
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
                    createdAt: Date(),
                    updatedAt: Date(),
                    status: "inprocess"
                )
                
                _ = try await eventRepository.createEvent(event)
                
                await MainActor.run {
                    isPublishing = false
                    showSuccess = true
                }
            } catch {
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
        let downloadURL = try await storageRef.downloadURL()
        
        return downloadURL.absoluteString
    }
    
    private func clearForm() {
        title = ""
        description = ""
        category = "Networking"
        date = Date()
        time = Date()
        deadlineDate = Date()
        location = ""
        locationDetails = ""
        latitude = nil
        longitude = nil
        selectedTags = []
        selectedCollegeIds = []
        selectedImage = nil
        imageURL = ""
        speakers = []
    }
}

// MARK: - Speaker Input Model

struct SpeakerInput: Identifiable {
    let id = UUID()
    var name: String
    var imageURL: String
}

// MARK: - Add Speaker View

struct AddSpeakerView: View {
    @Binding var speakers: [SpeakerInput]
    @Environment(\.dismiss) var dismiss
    
    @State private var name = ""
    @State private var imageURL = ""
    @State private var selectedImage: UIImage?
    @State private var showImagePicker = false
    @State private var isUploadingImage = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Speaker Details") {
                    TextField("Name", text: $name)
                }
                
                Section("Speaker Image") {
                    Button {
                        showImagePicker = true
                    } label: {
                        HStack {
                            Image(systemName: "photo.fill")
                            Text(selectedImage != nil ? "Change Image" : "Upload Image")
                            Spacer()
                            if isUploadingImage {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isUploadingImage)
                    
                    if let image = selectedImage {
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(height: 150)
                            .clipped()
                            .cornerRadius(12)
                        
                        Button("Remove Image", role: .destructive) {
                            selectedImage = nil
                            imageURL = ""
                        }
                    }
                }
            }
            .navigationTitle("Add Speaker")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        addSpeaker()
                    }
                    .disabled(name.isEmpty || (selectedImage == nil && imageURL.isEmpty) || isUploadingImage)
                }
            }
            .sheet(isPresented: $showImagePicker) {
                ImagePicker(image: $selectedImage)
            }
        }
    }
    
    private func addSpeaker() {
        Task {
            do {
                // Upload image if selected
                if let image = selectedImage,
                   let imageData = image.jpegData(compressionQuality: 0.8) {
                    isUploadingImage = true
                    imageURL = try await uploadSpeakerImage(imageData: imageData, speakerName: name)
                    isUploadingImage = false
                }
                
                await MainActor.run {
                    speakers.append(SpeakerInput(name: name, imageURL: imageURL))
                    dismiss()
                }
            } catch {
                print("Error uploading speaker image: \(error.localizedDescription)")
                isUploadingImage = false
            }
        }
    }
    
    private func uploadSpeakerImage(imageData: Data, speakerName: String) async throws -> String {
        let storage = Storage.storage()
        let timestamp = Int(Date().timeIntervalSince1970 * 1000)
        let sanitizedName = speakerName.replacingOccurrences(of: " ", with: "_")
        let filename = "\(sanitizedName)_\(timestamp).jpg"
        let storageRef = storage.reference().child("speaker_images/\(filename)")
        
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        
        _ = try await storageRef.putDataAsync(imageData, metadata: metadata)
        let downloadURL = try await storageRef.downloadURL()
        
        return downloadURL.absoluteString
    }
}

// MARK: - Map Location Picker

struct MapLocationPicker: View {
    @Binding var location: String
    @Binding var latitude: Double?
    @Binding var longitude: Double?
    @Environment(\.dismiss) var dismiss
    
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 28.6139, longitude: 77.209),
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )
    @State private var searchText = ""
    @State private var selectedCoordinate: CLLocationCoordinate2D?
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search Bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("Search location", text: $searchText)
                        .textFieldStyle(.plain)
                        .onSubmit {
                            searchLocation()
                        }
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                
                // Map
                Map(coordinateRegion: $region, annotationItems: selectedCoordinate != nil ? [MapPin(coordinate: selectedCoordinate!)] : []) { pin in
                    MapMarker(coordinate: pin.coordinate, tint: .red)
                }
                .onTapGesture { location in
                    let coordinate = convertTapToCoordinate(location)
                    selectedCoordinate = coordinate
                }
                
                // Coordinates Display
                if let coordinate = selectedCoordinate {
                    VStack(spacing: 8) {
                        Text("Selected Location")
                            .font(.headline)
                        Text("Lat: \(coordinate.latitude, specifier: "%.4f"), Lon: \(coordinate.longitude, specifier: "%.4f")")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color(.systemBackground))
                }
            }
            .navigationTitle("Pin Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        if let coordinate = selectedCoordinate {
                            latitude = coordinate.latitude
                            longitude = coordinate.longitude
                        }
                        dismiss()
                    }
                    .disabled(selectedCoordinate == nil)
                }
            }
        }
    }
    
    private func searchLocation() {
        let searchRequest = MKLocalSearch.Request()
        searchRequest.naturalLanguageQuery = searchText
        searchRequest.region = region
        
        let search = MKLocalSearch(request: searchRequest)
        search.start { response, error in
            guard let response = response, let firstItem = response.mapItems.first else {
                return
            }
            
            let coordinate = firstItem.placemark.coordinate
            region.center = coordinate
            selectedCoordinate = coordinate
            location = firstItem.name ?? searchText
        }
    }
    
    private func convertTapToCoordinate(_ tapLocation: CGPoint) -> CLLocationCoordinate2D {
        // This is a simplified version - you'd need proper coordinate conversion
        return region.center
    }
}

struct MapPin: Identifiable {
    let id = UUID()
    let coordinate: CLLocationCoordinate2D
}

// MARK: - Tag Chip

struct TagChip: View {
    let tag: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(tag)
                .font(.subheadline)
                .fontWeight(.medium)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.brandPrimary : Color(.systemGray6))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(16)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - College Chip

struct CollegeChip: View {
    let name: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(name)
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(isSelected ? Color.green : Color(.systemGray6))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    CreateEventView()
        .environmentObject(AuthViewModel())
}
