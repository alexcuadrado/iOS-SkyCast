//
//  LoinInViewController.swift
//  SkyCast3
//
//  Created by Marc Fermín Ferrer on 23/1/26.
//

import UIKit
import FirebaseCore
import FirebaseAuth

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
                self?.switchScreen(identificador: "tabBarController")
            }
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
    
}
