//
//  String+Extensions.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation

extension String {
    // MARK: - Validation
    
    var isValidEmail: Bool {
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", AppConstants.Validation.emailRegex)
        return emailPredicate.evaluate(with: self)
    }
    
    var isValidPhone: Bool {
        let phonePredicate = NSPredicate(format: "SELF MATCHES %@", AppConstants.Validation.phoneRegex)
        return phonePredicate.evaluate(with: self)
    }
    
    var isValidPassword: Bool {
        return count >= AppConstants.Validation.minPasswordLength
    }
    
    // MARK: - Trimming
    
    var trimmed: String {
        return trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    // MARK: - Empty Check
    
    var isNotEmpty: Bool {
        return !trimmed.isEmpty
    }
}
