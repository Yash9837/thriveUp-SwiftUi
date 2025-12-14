//
//  TermsAndConditionsView.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI

struct TermsAndConditionsView: View {
    
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Terms and Conditions")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .padding(.top)
                    
                    Text("Last Updated: December 11, 2025")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Divider()
                    
                    TermsSection(
                        title: "1. Acceptance of Terms",
                        content: """
                        By accessing and using ThriveUp, you accept and agree to be bound by the terms and provision of this agreement. If you do not agree to these terms, please do not use this service.
                        """
                    )
                    
                    TermsSection(
                        title: "2. User Accounts",
                        content: """
                        You are responsible for maintaining the confidentiality of your account and password. You agree to accept responsibility for all activities that occur under your account. ThriveUp reserves the right to refuse service, terminate accounts, or remove content at our sole discretion.
                        """
                    )
                    
                    TermsSection(
                        title: "3. Privacy Policy",
                        content: """
                        Your privacy is important to us. ThriveUp collects and uses personal information in accordance with our Privacy Policy. By using our service, you consent to the collection and use of information as described in the Privacy Policy.
                        """
                    )
                    
                    TermsSection(
                        title: "4. Event Participation",
                        content: """
                        Users can create, discover, and register for events through ThriveUp. Event organizers are solely responsible for the content, safety, and execution of their events. ThriveUp is not liable for any issues arising from event participation.
                        """
                    )
                    
                    TermsSection(
                        title: "5. User Content",
                        content: """
                        Users may post content including but not limited to text, photos, and videos. You retain ownership of your content, but grant ThriveUp a worldwide, non-exclusive license to use, reproduce, and distribute your content in connection with the service.
                        """
                    )
                    
                    TermsSection(
                        title: "6. Prohibited Conduct",
                        content: """
                        You agree not to:
                        • Post false, misleading, or fraudulent content
                        • Harass, abuse, or harm other users
                        • Violate any laws or regulations
                        • Impersonate others or misrepresent your affiliation
                        • Upload malicious code or spam
                        • Infringe on intellectual property rights
                        """
                    )
                    
                    TermsSection(
                        title: "7. Intellectual Property",
                        content: """
                        All content on ThriveUp, including but not limited to text, graphics, logos, and software, is the property of ThriveUp or its content suppliers and is protected by copyright and intellectual property laws.
                        """
                    )
                    
                    TermsSection(
                        title: "8. Limitation of Liability",
                        content: """
                        ThriveUp shall not be liable for any indirect, incidental, special, consequential, or punitive damages resulting from your use of or inability to use the service. This includes but is not limited to damages for loss of profits, data, or other intangibles.
                        """
                    )
                    
                    TermsSection(
                        title: "9. Modifications to Service",
                        content: """
                        ThriveUp reserves the right to modify or discontinue the service at any time without notice. We shall not be liable to you or any third party for any modification, suspension, or discontinuance of the service.
                        """
                    )
                    
                    TermsSection(
                        title: "10. Governing Law",
                        content: """
                        These terms shall be governed by and construed in accordance with applicable laws, without regard to its conflict of law provisions. Any disputes arising from these terms shall be resolved in the appropriate courts.
                        """
                    )
                    
                    TermsSection(
                        title: "11. Contact Information",
                        content: """
                        If you have any questions about these Terms and Conditions, please contact us at:
                        
                        Email: support@thriveup.com
                        """
                    )
                    
                    Divider()
                        .padding(.vertical)
                    
                    Text("By using ThriveUp, you acknowledge that you have read, understood, and agree to be bound by these Terms and Conditions.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .italic()
                        .padding(.bottom, 40)
                }
                .padding(.horizontal, 24)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct TermsSection: View {
    let title: String
    let content: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .fontWeight(.semibold)
            
            Text(content)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .lineSpacing(4)
        }
    }
}

#Preview {
    TermsAndConditionsView()
}
