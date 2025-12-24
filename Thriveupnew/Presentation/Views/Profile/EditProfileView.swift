//
//  EditProfileView.swift
//  ThriveUp
//
//  "Quirky & Lively" Premium Redesign - EXACT CreateEventView Style
//

import SwiftUI
import PhotosUI

struct EditProfileView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) var dismiss
    
    // Form Inputs
    @State private var name = ""
    @State private var bio = ""
    @State private var interests: [String] = []
    @State private var techStack: [String] = []
    @State private var clubName = ""
    
    @State private var interestInput = ""
    @State private var techInput = ""
    
    // Image State
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImageData: Data?
    @State private var clubPhotoItem: PhotosPickerItem?
    @State private var clubPhotoData: Data?
    
    // UI/Animation State
    @State private var animateEntry = false
    @State private var isBreathing = false
    @State private var isSaving = false
    
    // Available Interests & Tech for suggestions
    let suggestionInterests = ["Tech", "Design", "Music", "Sports", "Gaming", "Art", "Travel", "Food", "Books", "Fitness"]
    let suggestionTech = ["Swift", "Python", "JavaScript", "React", "Flutter", "Firebase", "Node.js", "AWS", "Docker", "Figma"]
    
    private var isOrganizer: Bool {
        authViewModel.currentUser?.isOrganizer == true
    }
    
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
                        
                        // 2. TALL PROFILE PICKER
                        imagePickerSection
                            .offset(y: animateEntry ? 0 : 20)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 3. ESSENTIALS (Name & Bio)
                        essentialsSection
                            .offset(y: animateEntry ? 0 : 30)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 4. CLUB (Organizers - Expanding Black Card Style)
                        if isOrganizer {
                            clubSection
                                .offset(y: animateEntry ? 0 : 40)
                                .opacity(animateEntry ? 1 : 0)
                        }
                        
                        // 5. INTERESTS (Capsule Chips) - Regular users only
                        if !isOrganizer {
                            interestsSection
                                .offset(y: animateEntry ? 0 : 50)
                                .opacity(animateEntry ? 1 : 0)
                        }
                        
                        // 6. TECH STACK (Capsule Chips) - Regular users only
                        if !isOrganizer {
                            techStackSection
                                .offset(y: animateEntry ? 0 : 60)
                                .opacity(animateEntry ? 1 : 0)
                        }
                        
                        // 7. SAVE BUTTON
                        saveButton
                            .offset(y: animateEntry ? 0 : 70)
                            .opacity(animateEntry ? 1 : 0)
                            .padding(.bottom, 60)
                    }
                    .padding(.top, 20)
                }
            }
        }
        .onAppear {
            loadUserData()
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                animateEntry = true
            }
            isBreathing = true
        }
        .onChange(of: selectedItem) { newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self) {
                    selectedImageData = data
                }
            }
        }
        .onChange(of: clubPhotoItem) { newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self) {
                    clubPhotoData = data
                }
            }
        }
    }
    
    // MARK: - COMPONENTS
    
    private var headerSection: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: -5) {
                Text("Edit")
                    .font(.system(size: 20, weight: .black))
                    .foregroundStyle(.secondary)
                    .tracking(2)
                    .opacity(0.8)
                Text("Your Profile")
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
    
    private var imagePickerSection: some View {
        PhotosPicker(selection: $selectedItem, matching: .images) {
            ZStack {
                if let data = selectedImageData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(height: 380)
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
                } else if let imageUrl = authViewModel.currentUser?.profileImageURL,
                          let url = URL(string: imageUrl) {
                    AsyncImage(url: url) { image in
                        image.resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(height: 380)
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
                    } placeholder: {
                        placeholderView
                    }
                } else {
                    placeholderView
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 32))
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
                        Image(systemName: "person.fill")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(.gray)
                    )
                Text("ADD PROFILE PHOTO")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(.gray)
                    .tracking(1)
            }
        }
        .frame(height: 380)
    }
    
    private var essentialsSection: some View {
        VStack(spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                TextField("Your Name", text: $name)
                    .font(.system(size: 36, weight: .black))
                    .kerning(-1)
                    .submitLabel(.next)
                    .tint(.primary)
                
                Rectangle()
                    .fill(name.isEmpty ? Color.gray.opacity(0.2) : Color.primary)
                    .frame(height: 4)
            }
            .padding(.horizontal, 8)
            
            VStack(alignment: .leading, spacing: 12) {
                Text("BIO")
                    .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                    .padding(.leading, 8)
                
                ZStack(alignment: .topLeading) {
                    if bio.isEmpty {
                        Text("Share what makes you awesome...")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(.gray.opacity(0.5))
                            .padding(.top, 16)
                            .padding(.leading, 20)
                    }
                    TextEditor(text: $bio)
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
    
    // MARK: - CLUB (Black Card Style like Category)
    private var clubSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("CLUB AFFILIATION")
                .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                .padding(.horizontal, 24)
            
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 16) {
                    // Club Logo Picker
                    PhotosPicker(selection: $clubPhotoItem, matching: .images) {
                        ZStack {
                            if let data = clubPhotoData, let uiImage = UIImage(data: data) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 60, height: 60)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                            } else if let url = authViewModel.currentUser?.clubPhotoURL,
                                      let photoURL = URL(string: url) {
                                AsyncImage(url: photoURL) { image in
                                    image.resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: 60, height: 60)
                                        .clipShape(RoundedRectangle(cornerRadius: 16))
                                } placeholder: {
                                    clubPlaceholder
                                }
                            } else {
                                clubPlaceholder
                            }
                            
                            // Camera badge
                            Image(systemName: "camera.fill")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(5)
                                .background(Color.blue)
                                .clipShape(Circle())
                                .offset(x: 22, y: 22)
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("CLUB NAME")
                            .font(.system(size: 10, weight: .heavy))
                            .tracking(1)
                            .foregroundStyle(.white.opacity(0.6))
                        
                        TextField("Enter club name", text: $clubName)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                            .tint(.white)
                    }
                    
                    Spacer()
                }
                .padding(20)
            }
            .background(
                LinearGradient(colors: [Color(white: 0.15), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .shadow(color: Color.black.opacity(0.2), radius: 12, x: 0, y: 6)
            .padding(.horizontal, 20)
        }
    }
    
    private var clubPlaceholder: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(Color.white.opacity(0.15))
            .frame(width: 60, height: 60)
            .overlay(
                Image(systemName: "building.2.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(.white.opacity(0.6))
            )
    }
    
    // MARK: - INTERESTS (Premium Card Style)
    private var interestsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("INTERESTS")
                    .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                
                Spacer()
                
                if !interests.isEmpty {
                    Text("\(interests.count) selected")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.thriveOrange)
                }
            }
            .padding(.horizontal, 24)
            
            VStack(spacing: 16) {
                // Selected Interests
                if !interests.isEmpty {
                    FlowLayout(spacing: 10) {
                        ForEach(interests, id: \.self) { item in
                            Button {
                                let generator = UIImpactFeedbackGenerator(style: .light)
                                generator.impactOccurred()
                                withAnimation(.spring(response: 0.3)) { interests.removeAll { $0 == item } }
                            } label: {
                                HStack(spacing: 6) {
                                    Text(item)
                                        .font(.system(size: 14, weight: .semibold))
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 10, weight: .bold))
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(Color.thriveOrange)
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                            }
                        }
                    }
                }
                
                // Add Interest Row
                HStack(spacing: 12) {
                    Image(systemName: "heart.fill")
                        .foregroundStyle(.thriveOrange)
                        .font(.system(size: 16))
                    
                    TextField("Add an interest...", text: $interestInput)
                        .font(.system(size: 16))
                        .onSubmit { addInterest() }
                    
                    Button {
                        addInterest()
                    } label: {
                        Text("Add")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(interestInput.isEmpty ? Color.gray : Color.thriveOrange)
                            .clipShape(Capsule())
                    }
                    .disabled(interestInput.isEmpty)
                }
                .padding(16)
                .background(Color(uiColor: .systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                
                // Quick Add Suggestions
                VStack(alignment: .leading, spacing: 8) {
                    Text("Quick add")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                    
                    FlowLayout(spacing: 8) {
                        ForEach(suggestionInterests.filter { !interests.contains($0) }.prefix(6), id: \.self) { tag in
                            Button {
                                let generator = UIImpactFeedbackGenerator(style: .light)
                                generator.impactOccurred()
                                withAnimation(.spring(response: 0.3)) { interests.append(tag) }
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "plus")
                                        .font(.system(size: 10, weight: .bold))
                                    Text(tag)
                                        .font(.system(size: 13, weight: .semibold))
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color.thriveOrange.opacity(0.1))
                                .foregroundStyle(.thriveOrange)
                                .clipShape(Capsule())
                            }
                        }
                    }
                }
            }
            .padding(20)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .shadow(color: Color.black.opacity(0.04), radius: 12, x: 0, y: 6)
            .padding(.horizontal, 20)
        }
    }
    
    // MARK: - TECH STACK (Premium Card Style)
    private var techStackSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("TECH STACK")
                    .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                
                Spacer()
                
                if !techStack.isEmpty {
                    Text("\(techStack.count) selected")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.blue)
                }
            }
            .padding(.horizontal, 24)
            
            VStack(spacing: 16) {
                // Selected Tech
                if !techStack.isEmpty {
                    FlowLayout(spacing: 10) {
                        ForEach(techStack, id: \.self) { item in
                            Button {
                                let generator = UIImpactFeedbackGenerator(style: .light)
                                generator.impactOccurred()
                                withAnimation(.spring(response: 0.3)) { techStack.removeAll { $0 == item } }
                            } label: {
                                HStack(spacing: 6) {
                                    Text(item)
                                        .font(.system(size: 14, weight: .semibold))
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 10, weight: .bold))
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(Color.blue)
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                            }
                        }
                    }
                }
                
                // Add Tech Row
                HStack(spacing: 12) {
                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                        .foregroundStyle(.blue)
                        .font(.system(size: 14))
                    
                    TextField("Add a technology...", text: $techInput)
                        .font(.system(size: 16))
                        .onSubmit { addTech() }
                    
                    Button {
                        addTech()
                    } label: {
                        Text("Add")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(techInput.isEmpty ? Color.gray : Color.blue)
                            .clipShape(Capsule())
                    }
                    .disabled(techInput.isEmpty)
                }
                .padding(16)
                .background(Color(uiColor: .systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                
                // Quick Add Suggestions
                VStack(alignment: .leading, spacing: 8) {
                    Text("Quick add")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                    
                    FlowLayout(spacing: 8) {
                        ForEach(suggestionTech.filter { !techStack.contains($0) }.prefix(6), id: \.self) { tag in
                            Button {
                                let generator = UIImpactFeedbackGenerator(style: .light)
                                generator.impactOccurred()
                                withAnimation(.spring(response: 0.3)) { techStack.append(tag) }
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "plus")
                                        .font(.system(size: 10, weight: .bold))
                                    Text(tag)
                                        .font(.system(size: 13, weight: .semibold))
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color.blue.opacity(0.1))
                                .foregroundStyle(.blue)
                                .clipShape(Capsule())
                            }
                        }
                    }
                }
            }
            .padding(20)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .shadow(color: Color.black.opacity(0.04), radius: 12, x: 0, y: 6)
            .padding(.horizontal, 20)
        }
    }
    
    // MARK: - SAVE BUTTON (Exact CreateEventView Style)
    private var saveButton: some View {
        Button {
            let generator = UIImpactFeedbackGenerator(style: .heavy)
            generator.impactOccurred()
            Task { await saveProfile() }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(isSaving ? "Saving..." : "Ready?")
                        .font(.system(size: 14, weight: .heavy))
                        .tracking(1)
                        .foregroundStyle(.white.opacity(0.8))
                    
                    Text(isSaving ? "Working magic..." : "Save Profile")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                }
                Spacer()
                if isSaving {
                    ProgressView()
                        .tint(.white)
                        .padding(12)
                        .background(Color.white.opacity(0.2))
                        .clipShape(Circle())
                } else {
                    Image(systemName: "checkmark")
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
        .disabled(isSaving)
        .opacity(isSaving ? 0.8 : 1)
        .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: isBreathing)
    }
    
    // MARK: - HELPERS
    
    private func loadUserData() {
        if let user = authViewModel.currentUser {
            name = user.name
            bio = user.bio ?? ""
            interests = user.interests
            techStack = user.techStack
            clubName = user.clubName ?? ""
        }
    }
    
    private func addInterest() {
        let trimmed = interestInput.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty && !interests.contains(trimmed) {
            withAnimation {
                interests.append(trimmed)
                interestInput = ""
            }
        }
    }
    
    private func addTech() {
        let trimmed = techInput.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty && !techStack.contains(trimmed) {
            withAnimation {
                techStack.append(trimmed)
                techInput = ""
            }
        }
    }
    
    private func saveProfile() async {
        isSaving = true
        defer { isSaving = false }
        
        do {
            if let data = selectedImageData {
                _ = try await authViewModel.updateProfileImage(imageData: data)
            }
            
            var clubPhotoURL: String? = authViewModel.currentUser?.clubPhotoURL
            if let clubData = clubPhotoData {
                clubPhotoURL = try await authViewModel.uploadClubPhoto(imageData: clubData)
            }
            
            if var user = authViewModel.currentUser {
                user.name = name
                user.bio = bio
                user.interests = interests
                user.techStack = techStack
                user.clubName = clubName.isEmpty ? nil : clubName
                user.clubPhotoURL = clubPhotoURL
                try await authViewModel.updateUserProfile(user: user)
                
                await MainActor.run {
                    dismiss()
                }
            }
        } catch {
            print("Error saving profile: \(error)")
        }
    }
}
