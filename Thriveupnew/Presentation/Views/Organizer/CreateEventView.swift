//
//  CreateEventView.swift
//  ThriveUp
//
//  Created on 12/13/25.
//

import SwiftUI
import PhotosUI

struct CreateEventView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var eventRepository = EventRepository()
    @Environment(\.dismiss) var dismiss
    
    @State private var title = ""
    @State private var description = ""
    @State private var category = "Networking"
    @State private var date = Date()
    @State private var time = Date()
    @State private var location = ""
    @State private var locationDetails = ""
    @State private var selectedTags: Set<String> = []
    @State private var customTag = ""
    @State private var selectedImage: PhotosPickerItem?
    @State private var imageURL = ""
    
    @State private var isPublishing = false
    @State private var showSuccess = false
    @State private var showError = false
    @State private var errorMessage = ""
    
    let availableTags = ["Tech", "Innovation", "Workshop", "Conference", "Meetup", "Seminar", "Competition", "Festival", "Social"]
    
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
                }
                
                // Location Section
                Section("Location") {
                    TextField("Venue/Location", text: $location)
                    TextField("Additional Details (Optional)", text: $locationDetails)
                }
                
                // Image Section
                Section("Event Image") {
                    TextField("Image URL", text: $imageURL)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                    
                    if !imageURL.isEmpty {
                        AsyncImage(url: URL(string: imageURL)) { phase in
                            switch phase {
                            case .success(let image):
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(height: 200)
                                    .clipped()
                                    .cornerRadius(12)
                            case .failure:
                                Text("Failed to load image")
                                    .foregroundColor(.secondary)
                            case .empty:
                                ProgressView()
                            @unknown default:
                                EmptyView()
                            }
                        }
                    }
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
        }
    }
    
    private var isFormValid: Bool {
        !title.isEmpty &&
        !description.isEmpty &&
        !location.isEmpty &&
        !imageURL.isEmpty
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
                let dateFormatter = DateFormatter()
                dateFormatter.dateFormat = "MMM dd, yyyy"
                let dateString = dateFormatter.string(from: date)
                
                let timeFormatter = DateFormatter()
                timeFormatter.dateFormat = "h:mm a"
                let timeString = timeFormatter.string(from: time)
                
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
                    speakers: [],
                    userId: userId,
                    description: description,
                    tags: Array(selectedTags)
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
    
    private func clearForm() {
        title = ""
        description = ""
        category = "Networking"
        date = Date()
        time = Date()
        location = ""
        locationDetails = ""
        selectedTags = []
        imageURL = ""
    }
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
    }
}

#Preview {
    CreateEventView()
        .environmentObject(AuthViewModel())
}
