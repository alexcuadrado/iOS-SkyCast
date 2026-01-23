//
//  ViewController.swift
//  SkyCast3
//
//  Created by Marc Fermín Ferrer on 22/1/26.
//

import UIKit
import FirebaseAuth

class CreateAccountController: UIViewController {

    @IBOutlet weak var emailTextField: UITextField!
    
    @IBOutlet weak var passwordTextField: UITextField!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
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
    
        
    
    @IBAction func signUpButton(_ sender: Any) {
        // Validación de campos vacíos
        guard let email = emailTextField.text, !email.isEmpty,
              let password = passwordTextField.text, !password.isEmpty else {
            
            self.showAlert(title: "Error", message: "Please fill in all fields.")
            return
        }
        
        // Registro en Firebase
        Auth.auth().createUser(withEmail: email, password: password) { authResult, error in
            
            if let e = error {
                // Error de Firebase (ej: email mal formado, contraseña corta, etc.)
                self.showAlert(title: "Registration Error", message: e.localizedDescription)
            } else {
                // Éxito
                    
                DispatchQueue.main.async {
                    self.performSegue(withIdentifier: "afterSignUp", sender: self)
                }
            }
        }
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "afterSignUp" {
            if let destinoVC = segue.destination as? LogInViewController {
                // Pasamos los DATOS, no intentamos tocar los campos de texto todavía
                destinoVC.emailTemporal = emailTextField.text
                destinoVC.passwordTemporal = passwordTextField.text
            }
        }
    }
    
    @IBAction func logInButton(_ sender: Any) {
        switchScreen(identificador: "LogInVC")
    }
    
    func switchScreen(identificador: String) {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        
        let nuevaVC = storyboard.instantiateViewController(withIdentifier: identificador)
        
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else { return }
        
        window.rootViewController = nuevaVC
        
        UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve, animations: nil)
    }
    
}

