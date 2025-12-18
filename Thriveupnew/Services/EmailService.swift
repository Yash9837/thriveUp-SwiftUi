//
//  EmailService.swift
//  ThriveUp
//
//  Created on 12/18/25.
//

import Foundation
import FirebaseFunctions

/// Email service for sending OTP and verification emails
/// Uses Firebase Functions with free email services
class EmailService {
    static let shared = EmailService()
    private let functions = Functions.functions()
    
    private init() {}
    
    // MARK: - Send OTP via Firebase Functions
    
    /// Send OTP using Firebase Functions (calls backend email service)
    /// Free options: Resend, Brevo (SendinBlue), or Gmail SMTP
    func sendOTPEmail(to email: String, otp: String) async throws {
        let data: [String: Any] = [
            "email": email,
            "otp": otp,
            "type": "verification"
        ]
        
        do {
            let result = try await functions.httpsCallable("sendOTPEmail").call(data)
            print("✅ OTP email sent successfully: \(result.data)")
        } catch {
            print("❌ Failed to send OTP email: \(error.localizedDescription)")
            throw EmailError.sendFailed(error.localizedDescription)
        }
    }
    
    // MARK: - Alternative: Direct Email Services (Free Tiers)
    
    /// Send OTP using Resend API (Free: 100 emails/day, 3,000/month)
    /// https://resend.com - No credit card required for free tier
    func sendOTPViaResend(to email: String, otp: String) async throws {
        let apiKey = "re_37Vrtv8U_2gBVTZbeEVwCRd9Q8FyM5LZe"
        
        // For testing without verified domain, can only send to guptayas9837@gmail.com
        // To send to any email, verify a domain at resend.com/domains
        let emailData: [String: Any] = [
            "from": "ThriveUp <onboarding@resend.dev>",
            "to": [email],
            "subject": "Your ThriveUp Verification Code",
            "html": generateOTPEmailHTML(otp: otp),
            "text": "Your ThriveUp verification code is: \(otp). This code will expire in 5 minutes."
        ]
        
        guard let url = URL(string: "https://api.resend.com/emails") else {
            print("❌ Invalid URL")
            throw EmailError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: emailData)
        } catch {
            print("❌ JSON serialization error: \(error)")
            throw EmailError.sendFailed("Failed to serialize email data")
        }
        
        print("📧 Sending OTP to \(email) via Resend...")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            let responseString = String(data: data, encoding: .utf8) ?? "No response"
            
            guard let httpResponse = response as? HTTPURLResponse else {
                print("❌ Invalid HTTP response")
                throw EmailError.sendFailed("Invalid response from server")
            }
            
            print("📊 Status code: \(httpResponse.statusCode)")
            
            if (200...299).contains(httpResponse.statusCode) {
                print("✅ OTP sent successfully via Resend!")
                print("📧 Email delivered to: \(email)")
            } else {
                print("❌ HTTP error \(httpResponse.statusCode): \(responseString)")
                
                // Check if it's the domain verification error
                if responseString.contains("verify a domain") {
                    print("⚠️ RESEND LIMITATION: Without a verified domain, emails can only be sent to guptayas9837@gmail.com")
                    print("💡 Solutions:")
                    print("   1. For testing: Users must use guptayas9837@gmail.com email")
                    print("   2. For production: Verify a domain at resend.com/domains")
                    print("   3. Alternative: Use console OTP for development (check logs)")
                    
                    // For development, still throw error but with helpful message
                    throw EmailError.sendFailed("Email can only be sent to guptayas9837@gmail.com without domain verification. Verify a domain at resend.com/domains to send to any email.")
                }
                
                throw EmailError.sendFailed("HTTP \(httpResponse.statusCode): \(responseString)")
            }
        } catch let error as EmailError {
            throw error
        } catch {
            print("❌ Network error: \(error.localizedDescription)")
            throw EmailError.sendFailed("Network error: \(error.localizedDescription)")
        }
    }
    
    /// Send OTP using Brevo (SendinBlue) API (Free: 300 emails/day)
    /// https://www.brevo.com - No credit card required
    func sendOTPViaBrevo(to email: String, otp: String) async throws {
        let apiKey = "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"
        
        let emailData: [String: Any] = [
            "sender": ["email": "guptayas9837@gmail.com", "name": "ThriveUp"],
            "to": [["email": email]],
            "subject": "Your ThriveUp Verification Code",
            "htmlContent": generateOTPEmailHTML(otp: otp)
        ]
        
        guard let url = URL(string: "https://api.brevo.com/v3/smtp/email") else {
            throw EmailError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "api-key")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: emailData)
        
        print("📧 Sending OTP via Brevo to: \(email)")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        let responseString = String(data: data, encoding: .utf8) ?? "No response"
        
        guard let httpResponse = response as? HTTPURLResponse else {
            print("❌ Invalid HTTP response")
            throw EmailError.sendFailed("Invalid response from server")
        }
        
        print("📊 Status code: \(httpResponse.statusCode)")
        
        if (200...299).contains(httpResponse.statusCode) {
            print("✅ OTP sent successfully via Brevo!")
            print("📧 Email delivered to: \(email)")
        } else {
            print("❌ HTTP error \(httpResponse.statusCode): \(responseString)")
            throw EmailError.sendFailed("HTTP \(httpResponse.statusCode): \(responseString)")
        }
    }
    
    /// Send OTP using Mailgun API (Free: 5,000 emails/month for 3 months)
    /// https://www.mailgun.com - Requires domain verification
    func sendOTPViaMailgun(to email: String, otp: String) async throws {
        let apiKey = "YOUR_MAILGUN_API_KEY"
        let domain = "YOUR_MAILGUN_DOMAIN" // e.g., "mg.yourdomain.com"
        
        var components = URLComponents(string: "https://api.mailgun.net/v3/\(domain)/messages")!
        
        let parameters: [String: String] = [
            "from": "ThriveUp <noreply@\(domain)>",
            "to": email,
            "subject": "Your ThriveUp Verification Code",
            "html": generateOTPEmailHTML(otp: otp)
        ]
        
        var request = URLRequest(url: components.url!)
        request.httpMethod = "POST"
        
        let authData = "api:\(apiKey)".data(using: .utf8)!
        let base64Auth = authData.base64EncodedString()
        request.setValue("Basic \(base64Auth)", forHTTPHeaderField: "Authorization")
        
        var body = ""
        for (key, value) in parameters {
            if !body.isEmpty { body += "&" }
            body += "\(key)=\(value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"
        }
        request.httpBody = body.data(using: .utf8)
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw EmailError.sendFailed("HTTP error")
        }
        
        print("✅ OTP sent via Mailgun: \(String(data: data, encoding: .utf8) ?? "")")
    }
    
    // MARK: - HTML Email Template
    
    private func generateOTPEmailHTML(otp: String) -> String {
        return """
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="UTF-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <title>Verify Your Email</title>
        </head>
        <body style="margin: 0; padding: 0; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif;">
            <table width="100%" cellpadding="0" cellspacing="0" style="background-color: #f4f4f4; padding: 40px 20px;">
                <tr>
                    <td align="center">
                        <table width="600" cellpadding="0" cellspacing="0" style="background-color: #ffffff; border-radius: 12px; overflow: hidden; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
                            <!-- Header -->
                            <tr>
                                <td style="background: linear-gradient(135deg, #6366f1 0%, #8b5cf6 100%); padding: 40px; text-align: center;">
                                    <h1 style="color: #ffffff; margin: 0; font-size: 28px; font-weight: bold;">ThriveUp</h1>
                                    <p style="color: #ffffff; margin: 10px 0 0 0; font-size: 16px; opacity: 0.9;">Email Verification</p>
                                </td>
                            </tr>
                            
                            <!-- Content -->
                            <tr>
                                <td style="padding: 40px;">
                                    <h2 style="color: #1f2937; margin: 0 0 20px 0; font-size: 24px;">Verify Your Email Address</h2>
                                    <p style="color: #6b7280; margin: 0 0 30px 0; font-size: 16px; line-height: 1.6;">
                                        Thank you for signing up with ThriveUp! To complete your registration, please use the verification code below:
                                    </p>
                                    
                                    <!-- OTP Box -->
                                    <table width="100%" cellpadding="0" cellspacing="0">
                                        <tr>
                                            <td align="center" style="padding: 30px 0;">
                                                <div style="background-color: #f9fafb; border: 2px dashed #6366f1; border-radius: 12px; padding: 20px; display: inline-block;">
                                                    <p style="margin: 0 0 10px 0; color: #6b7280; font-size: 14px; text-transform: uppercase; letter-spacing: 1px;">Your Verification Code</p>
                                                    <p style="margin: 0; color: #1f2937; font-size: 36px; font-weight: bold; letter-spacing: 8px; font-family: 'Courier New', monospace;">\(otp)</p>
                                                </div>
                                            </td>
                                        </tr>
                                    </table>
                                    
                                    <p style="color: #6b7280; margin: 30px 0 0 0; font-size: 14px; line-height: 1.6;">
                                        This code will expire in <strong>5 minutes</strong>. If you didn't request this code, please ignore this email.
                                    </p>
                                </td>
                            </tr>
                            
                            <!-- Footer -->
                            <tr>
                                <td style="background-color: #f9fafb; padding: 30px; text-align: center; border-top: 1px solid #e5e7eb;">
                                    <p style="margin: 0 0 10px 0; color: #6b7280; font-size: 14px;">
                                        Need help? Contact us at <a href="mailto:support@thriveup.com" style="color: #6366f1; text-decoration: none;">support@thriveup.com</a>
                                    </p>
                                    <p style="margin: 0; color: #9ca3af; font-size: 12px;">
                                        © 2025 ThriveUp. All rights reserved.
                                    </p>
                                </td>
                            </tr>
                        </table>
                    </td>
                </tr>
            </table>
        </body>
        </html>
        """
    }
}

// MARK: - Email Error

enum EmailError: LocalizedError {
    case invalidURL
    case sendFailed(String)
    case invalidAPIKey
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid email service URL"
        case .sendFailed(let reason):
            return "Failed to send email: \(reason)"
        case .invalidAPIKey:
            return "Invalid API key for email service"
        }
    }
}
