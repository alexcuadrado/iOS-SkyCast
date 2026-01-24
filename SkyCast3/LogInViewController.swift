//
//  LoinInViewController.swift
//  SkyCast3
//
//  Created by Marc Fermín Ferrer on 23/1/26.
//

import UIKit
import FirebaseCore
import FirebaseAuth

struct Credentials {
    var username: String
    var password: String
}

enum KeychainError: Error {
    case noPassword
    case unexpectedPasswordData
    case unhandledError(status: OSStatus)
}

class LogInViewController: UIViewController {

    @IBOutlet weak var emailTextField: UITextField!
    
    @IBOutlet weak var paswordTextField: UITextField!
    
    var emailTemporal: String?
    var passwordTemporal: String?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        emailTextField.text = emailTemporal
        paswordTextField.text = passwordTemporal
    }

    func deleteKeyChainItem(email: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: email,
            kSecAttrService as String: "AppLoginService"
        ]

        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unhandledError(status: status)
        }
    }
    
    @IBAction func logInButtonPressed(_ sender: Any) {
        // Validación de campos vacíos
        guard let email = emailTextField.text, !email.isEmpty,
              let password = paswordTextField.text, !password.isEmpty else {
            
            self.showAlert(title: "Error", message: "Please fill in all fields.")
            return
        }
        
        Auth.auth().signIn(withEmail: email, password: password) { [weak self] authResult, error in
            guard self != nil else { return }
            if let e = error {
                self?.showAlert(title: "Login Error", message: e.localizedDescription)
            } else {
                // Éxito
                do {
                    let created = try self?.addToKeyChain(email: email, password: password) ?? false
                    if created {
                        self?.showAlertWithNavigation(title: "Keychain key created", message: "Your credentials have been saved on keychain for future FaceID accesses", destinationIdentifer: "tabBarController")
                    } else {
                        self?.switchScreen(identificador: "tabBarController")
                    }
                } catch {
                    print("No se pudo guardar: \(error)")
                    if case KeychainError.unhandledError(let status) = error {
                        let msg = SecCopyErrorMessageString(status, nil) as String? ?? "Unknown OSStatus"
                        self?.showAlert(title: "Keychain error", message: "\(msg) (\(status))")
                    } else {
                        self?.showAlert(title: "Keychain error", message: "Couldn't save your credentials in the keychain")
                    }
                }
            }
        }
        
        
    }
    
    func addToKeyChain(email: String, password: String) throws -> Bool {
        guard let passwordData = password.data(using: .utf8) else {
            throw KeychainError.unexpectedPasswordData
        }

        // 1. Creamos la restricción de Face ID
        var accessError: Unmanaged<CFError>?
        let access = SecAccessControlCreateWithFlags(
            nil,
            kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly,
            .biometryCurrentSet,
            &accessError
        )
        if access == nil {
            let msg = (accessError?.takeRetainedValue().localizedDescription) ?? "Unknown access control error"
            print("SecAccessControlCreateWithFlags error: \(msg)")
            throw KeychainError.unhandledError(status: errSecParam)
        }

        // 2. Añadimos 'kSecAttrAccessControl' al diccionario
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: email,
            kSecAttrService as String: "AppLoginService",
            kSecAttrAccessControl as String: access as Any,
            kSecValueData as String: passwordData
        ]

        let status = SecItemAdd(query as CFDictionary, nil)

        if status == errSecDuplicateItem {
            try deleteKeyChainItem(email: email)
            let retryStatus = SecItemAdd(query as CFDictionary, nil)
            guard retryStatus == errSecSuccess else {
                throw KeychainError.unhandledError(status: retryStatus)
            }
            return false
        } else if status != errSecSuccess {
            throw KeychainError.unhandledError(status: status)
        }
        return true
    }

    func updateKeyChainItem(email: String, password: String) throws {
        guard let passwordData = password.data(using: .utf8) else {
            throw KeychainError.unexpectedPasswordData
        }
        
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: email,
            kSecAttrService as String: "AppLoginService"
        ]
        
        // Solo los datos que van a cambiar
        let attributesToUpdate: [String: Any] = [
            kSecValueData as String: passwordData
        ]
        
        let status = SecItemUpdate(query as CFDictionary, attributesToUpdate as CFDictionary)
        
        guard status == errSecSuccess else {
            throw KeychainError.unhandledError(status: status)
        }
    }
    
    
    
    @IBAction func signUpButton(_ sender: Any) {
        switchScreen(identificador: "CreateAccVC")
    }
    
    
    func switchScreen(identificador: String) {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        
        let nuevaVC = storyboard.instantiateViewController(withIdentifier: identificador)
        
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else { return }
        
        window.rootViewController = nuevaVC
        
        UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve, animations: nil)
    }
    
    func showAlert(title: String, message: String) {
        // Creamos la alerta
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        
        // Añadimos el botón "OK"
        let okAction = UIAlertAction(title: "OK", style: .default, handler: nil)
        alert.addAction(okAction)
        
        // Presentamos la alerta en pantalla
        self.present(alert, animated: true, completion: nil)
    }
    
    func showAlertWithNavigation(title: String, message: String, destinationIdentifer: String? = nil) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        
        let okAction = UIAlertAction(title: "OK", style: .default) { _ in
            self.switchScreen(identificador: destinationIdentifer!)
        }
        
        alert.addAction(okAction)
        self.present(alert, animated: true)
    }
    
}
