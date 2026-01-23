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
        do {
            let userDetected = try fetchCualquierCredencial()
            
            // Si llegamos aquí, tenemos usuario y pass
            print("He encontrado a: \(userDetected.username)")
            print("He encontrado a: \(userDetected.password)")
            
        } catch {
            // Si no hay nada (-25300) o cancela, simplemente no hacemos nada
            // y dejamos que el usuario escriba manualmente.
            print("No hay credenciales previas o el usuario canceló el Face ID.")
        }
    }
    

    func authenticateUser() {
        let context = LAContext()
        var error: NSError?

        // 1. Verificamos si el dispositivo permite biometría (Face ID o Touch ID)
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            
            // 2. Lanzamos la alerta
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "this si for security reasons") { success, authenticationError in
                
                if success {
                    print("¡Éxito! Usuario autenticado.")
                    DispatchQueue.main.async {
                        self.switchScreen(identificador: "tabBarController")  
                    }
                    
                    // Aquí navegas a la siguiente pantalla
                } else {
                    // Maneja el error (ej. mostrar un mensaje o pedir contraseña manual)
                }
                
            }
        } else {
            // El dispositivo no tiene biometría o no está configurada
            let e = error?.localizedDescription ?? "You don't have biometrics or you don't have them configured"
            self.showAlert(title: "Biometrics not available", message: e)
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
        let context = LAContext()
        context.localizedReason = "Inicia sesión automáticamente"
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "AppLoginService", // Buscamos por el nombre de la App
            kSecMatchLimit as String: kSecMatchLimitOne,   // Dame el primero que encuentres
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
        
        guard let existingItem = item as? [String: Any],
              let email = existingItem[kSecAttrAccount as String] as? String,
              let passwordData = existingItem[kSecValueData as String] as? Data,
              let password = String(data: passwordData, encoding: .utf8) else {
            throw KeychainError.unexpectedPasswordData
        }
        
        return Credentials(username: email, password: password)
    }
    
}

