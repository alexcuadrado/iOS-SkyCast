//
//  ViewController.swift
//  SkyCast3
//
//  Created by Marc Fermín Ferrer on 22/1/26.
//

import UIKit
import LocalAuthentication

class ViewController: UIViewController {
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
    }
    
    
    @IBAction func faceIDButton(_ sender: Any) {
        authenticateUser { [weak self] success in
            guard let self = self else { return }
            guard success else { return }
            
            do {
                let credentials = try self.fetchTodasLasCredenciales()
                
                if credentials.isEmpty {
                    self.showAlert(title: "No credentials found", message: "To sign in with Face ID, a user must first log in so credentials are saved in the keychain.")
                    return
                }
                
                if credentials.count == 1, let only = credentials.first {
                    self.navigateToLogin(with: only)
                } else {
                    self.presentCredentialPicker(credentials, sender: sender)
                }
                
            } catch {
                // Si no hay nada (-25300) o cancela, simplemente no hacemos nada
                // y dejamos que el usuario escriba manualmente.
                print("No hay credenciales previas o el usuario canceló el Face ID.")
                self.showAlert(title: "No credentials found", message: "To sign in with Face ID, a user must first log in so credentials are saved in the keychain.")
            }
        }
    }
    
    // coment para test de git q xcode esta tonto
    func authenticateUser(completion: @escaping (Bool) -> Void) {
        let context = LAContext()
        var error: NSError?

        // 1. Verificamos si el dispositivo permite biometría (Face ID o Touch ID)
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            
            // 2. Lanzamos la alerta
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "this si for security reasons") { success, authenticationError in
                
                if success {
                    print("¡Éxito! Usuario autenticado.")
                    DispatchQueue.main.async { completion(true) }
                } else {
                    // Maneja el error (ej. mostrar un mensaje o pedir contraseña manual)
                    DispatchQueue.main.async { completion(false) }
                }
                
            }
        } else {
            // El dispositivo no tiene biometría o no está configurada
            let e = error?.localizedDescription ?? "You don't have biometrics or you don't have them configured"
            self.showAlert(title: "Biometrics not available", message: e)
            completion(false)
        }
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
    
    func fetchCualquierCredencial() throws -> Credentials {
        let credentials = try fetchTodasLasCredenciales()
        guard let first = credentials.first else {
            throw KeychainError.noPassword
        }
        return first
    }
    
    func fetchTodasLasCredenciales() throws -> [Credentials] {
        let context = LAContext()
        context.localizedReason = "Inicia sesión automáticamente"
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "AppLoginService", // Buscamos por el nombre de la App
            kSecMatchLimit as String: kSecMatchLimitAll,   // Dame todos
            kSecReturnAttributes as String: true,          // Necesito el Email (Account)
            kSecReturnData as String: true,                // Necesito la Password
            kSecUseAuthenticationContext as String: context,
            kSecUseOperationPrompt as String: "Accede con Face ID"
        ]
        
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        
        guard status == errSecSuccess else {
            throw KeychainError.unhandledError(status: status)
        }
        
        guard let items = item as? [[String: Any]] else {
            throw KeychainError.unexpectedPasswordData
        }
        
        var results: [Credentials] = []
        for existingItem in items {
            guard let email = existingItem[kSecAttrAccount as String] as? String,
                  let passwordData = existingItem[kSecValueData as String] as? Data,
                  let password = String(data: passwordData, encoding: .utf8) else {
                continue
            }
            results.append(Credentials(username: email, password: password))
        }
        
        return results
    }
    
    func presentCredentialPicker(_ credentials: [Credentials], sender: Any) {
        let alert = UIAlertController(title: "Selecciona un usuario", message: nil, preferredStyle: .actionSheet)
        
        for cred in credentials {
            let action = UIAlertAction(title: cred.username, style: .default) { _ in
                self.navigateToLogin(with: cred)
            }
            alert.addAction(action)
        }
        
        let cancel = UIAlertAction(title: "Cancelar", style: .cancel, handler: nil)
        alert.addAction(cancel)
        
        if let popover = alert.popoverPresentationController {
            if let view = sender as? UIView {
                popover.sourceView = view
                popover.sourceRect = view.bounds
            } else {
                popover.sourceView = self.view
                popover.sourceRect = CGRect(x: self.view.bounds.midX, y: self.view.bounds.midY, width: 0, height: 0)
            }
        }
        
        self.present(alert, animated: true)
    }
    
    func navigateToLogin(with credentials: Credentials) {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        guard let loginVC = storyboard.instantiateViewController(withIdentifier: "LogInVC") as? LogInViewController else {
            return
        }
        loginVC.emailTemporal = credentials.username
        loginVC.passwordTemporal = credentials.password
        
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else { return }
        
        window.rootViewController = loginVC
        UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve, animations: nil)
    }
    
}

