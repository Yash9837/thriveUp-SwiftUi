//
//  View+Extensions.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI

extension View {
    // MARK: - Loading Overlay
    
    func loading(_ isLoading: Bool) -> some View {
        self.overlay {
            if isLoading {
                ZStack {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                    
                    ProgressView()
                        .scaleEffect(1.5)
                        .tint(.white)
                }
            }
        }
    }
    
    // MARK: - Keyboard Dismissal
    
    func dismissKeyboardOnTap() -> some View {
        self.onTapGesture {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                           to: nil, from: nil, for: nil)
        }
    }
    
    // MARK: - Corner Radius
    
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
    
    // MARK: - Navigation Bar
    
    func navigationBarTitleColor(_ color: Color) -> some View {
        self.modifier(NavigationBarTitleColorModifier(color: color))
    }
    
    // MARK: - Error Alert
    
    func errorAlert(error: Binding<Error?>) -> some View {
        self.alert("Error", isPresented: .constant(error.wrappedValue != nil)) {
            Button("OK") {
                error.wrappedValue = nil
            }
        } message: {
            if let error = error.wrappedValue {
                Text(error.localizedDescription)
            }
        }
    }
    
    // MARK: - Success Alert
    
    func successAlert(title: String, message: String, isPresented: Binding<Bool>) -> some View {
        self.alert(title, isPresented: isPresented) {
            Button("OK") {
                isPresented.wrappedValue = false
            }
        } message: {
            Text(message)
        }
    }
}

// MARK: - Rounded Corner Shape

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

// MARK: - Navigation Bar Title Color Modifier

struct NavigationBarTitleColorModifier: ViewModifier {
    let color: Color
    
    func body(content: Content) -> some View {
        content
            .onAppear {
                let appearance = UINavigationBarAppearance()
                appearance.configureWithOpaqueBackground()
                appearance.titleTextAttributes = [.foregroundColor: UIColor(color)]
                appearance.largeTitleTextAttributes = [.foregroundColor: UIColor(color)]
                
                UINavigationBar.appearance().standardAppearance = appearance
                UINavigationBar.appearance().scrollEdgeAppearance = appearance
            }
    }
}
