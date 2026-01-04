//
//  RegistrationDetailView.swift
//  ThriveUp
//
//  Created on 1/4/26.
//  Bento Grid Layout Redesign
//

import SwiftUI

struct RegistrationDetailView: View {
    let registration: RegistrationModel
    let eventName: String
    let userImage: String?
    @Binding var isPresented: Bool
    
    // Animation State
    @State private var animateContent = false
    
    var body: some View {
        ZStack {
            // Background
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    
                    // MARK: - 1. Header & Close
                    HStack(alignment: .center) {
                        Text("Candidate")
                            .font(.system(size: 34, weight: .black))
                            .foregroundStyle(Color.primary)
                        
                        Spacer()
                        
                        Button {
                            isPresented = false
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(Color.black)
                                .clipShape(Circle())
                                .shadow(color: Color.black.opacity(0.1), radius: 5)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 30)
                    .padding(.bottom, 10)
                    
                    // MARK: - 2. Top Row: Profile + Status
                    // MARK: - 2. Top Row: Profile
                    ZStack(alignment: .bottomLeading) {
                        Color.white
                        
                        // Image Layer
                        GeometryReader { geo in
                            if let imageUrl = userImage, !imageUrl.isEmpty {
                                AsyncImage(url: URL(string: imageUrl)) { image in
                                    image.resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: geo.size.width, height: geo.size.height)
                                        .clipped()
                                } placeholder: {
                                    Color.gray.opacity(0.1)
                                }
                            } else {
                                ZStack {
                                    Color.gray.opacity(0.1)
                                    Image(systemName: "person.fill")
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                        .frame(width: 80)
                                        .foregroundStyle(.gray.opacity(0.3))
                                }
                            }
                        }
                        
                        // Gradient Overlay
                        LinearGradient(
                            colors: [.black.opacity(0.8), .black.opacity(0.2), .clear],
                            startPoint: .bottom,
                            endPoint: .top
                        )
                        
                        // Text Info
                        VStack(alignment: .leading, spacing: 6) {
                            Text(registration.userName)
                                .font(.system(size: 28, weight: .heavy))
                                .foregroundStyle(.white)
                                .lineLimit(2)
                                .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 2)
                            
                            HStack(spacing: 8) {
                                Image(systemName: "calendar.badge.clock")
                                    .font(.system(size: 14))
                                Text(eventName)
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            .foregroundStyle(.white.opacity(0.9))
                            .lineLimit(1)
                        }
                        .padding(24)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 240)
                    .clipShape(RoundedRectangle(cornerRadius: 32))
                    .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 6)
                    .padding(.horizontal, 20)
                    .offset(y: animateContent ? 0 : 20)
                    .opacity(animateContent ? 1 : 0)
                    
                    // MARK: - 3. Academic Details (List Style)
                    VStack(alignment: .leading, spacing: 0) {
                        BentoHeader(title: "ACADEMIC INFO", color: .purple)
                            .padding(20)
                            .padding(.bottom, -8)
                        
                        VStack(spacing: 0) {
                            OrganizerRegistrationDetailRow(icon: "graduationcap.fill", label: "Course", value: registration.course)
                            OrganizerRegistrationDetailRow(icon: "book.fill", label: "Department", value: registration.department)
                            OrganizerRegistrationDetailRow(icon: "calendar.circle.fill", label: "Year", value: registration.yearOfStudy)
                            OrganizerRegistrationDetailRow(icon: "number.square.fill", label: "Section", value: registration.section)
                            OrganizerRegistrationDetailRow(icon: "barcode", label: "Reg No", value: registration.registrationNo)
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20)
                    }
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                    .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 5)
                    .padding(.horizontal, 20)
                    .offset(y: animateContent ? 0 : 30)
                    .opacity(animateContent ? 1 : 0)
                    
                    // MARK: - 4. Contact & Ticket (List Style)
                    VStack(alignment: .leading, spacing: 0) {
                        BentoHeader(title: "CONTACT & TICKET", color: .blue)
                            .padding(20)
                            .padding(.bottom, -8)
                        
                        VStack(spacing: 0) {
                            OrganizerRegistrationDetailRow(icon: "ticket.fill", label: "Ticket #", value: registration.ticketNumber ?? "N/A")
                            OrganizerRegistrationDetailRow(icon: "envelope.fill", label: "Email", value: registration.userEmail)
                            OrganizerRegistrationDetailRow(icon: "phone.fill", label: "Phone", value: registration.contactNumber)
                            OrganizerRegistrationDetailRow(icon: "person.bust.fill", label: "Advisor", value: registration.facultyAdvisor)
                            OrganizerRegistrationDetailRow(icon: "clock.fill", label: "Registered", value: registration.registeredAt.formatted(date: .abbreviated, time: .shortened))
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20)
                    }
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                    .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 5)
                    .padding(.horizontal, 20)
                    .offset(y: animateContent ? 0 : 40)
                    .opacity(animateContent ? 1 : 0)
                    
                    Spacer(minLength: 50)
                }
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                animateContent = true
            }
        }
    }
}

// MARK: - Bento Components

struct BentoDetailStatCard: View {
    let value: String
    let label: String
    let icon: String
    let bgColor: Color
    let textColor: Color
    let height: CGFloat
    
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            GeometryReader { geo in
                Image(systemName: icon)
                    .font(.system(size: 32))
                    .foregroundStyle(textColor.opacity(0.2))
                    .offset(x: geo.size.width - 40, y: 10)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.system(size: 24, weight: .black))
                    .foregroundStyle(textColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                
                Text(label)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(textColor.opacity(0.8))
            }
            .padding(14)
        }
        .frame(height: height)
        .background(bgColor)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: bgColor.opacity(0.3), radius: 8, x: 0, y: 4)
    }
}

struct BentoHeader: View {
    let title: String
    let color: Color
    
    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 12, weight: .heavy))
                .tracking(1)
                .foregroundStyle(color)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(color.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 6))
            Spacer()
        }
    }
}

struct InfoPill: View {
    let icon: String
    let text: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(color)
            
            Text(text)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
            
            Spacer()
        }
        .padding(12)
        .background(Color(uiColor: .systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct OrganizerRegistrationDetailRow: View {
    let icon: String
    let label: String
    let value: String?
    
    var body: some View {
        if let val = value, !val.isEmpty {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundStyle(.gray.opacity(0.5))
                    .frame(width: 24)
                
                Text(label)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 80, alignment: .leading)
                
                Text(val)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                
                Spacer()
            }
            .padding(.vertical, 12)
            .overlay(alignment: .bottom) {
                Rectangle().fill(Color.gray.opacity(0.1)).frame(height: 1)
            }
        }
    }
}

#Preview {
    RegistrationDetailView(
        registration: RegistrationModel(
            eventId: "1",
            uid: "1",
            name: "Yash Ganorkar",
            course: "B.Tech",
            department: "Computer Science",
            section: "B",
            yearOfStudy: "3rd Year",
            status: "confirmed",
            ticketNumber: "1234"
        ),
        eventName: "Design Workshop 2024",
        userImage: nil,
        isPresented: .constant(true)
    )
}
