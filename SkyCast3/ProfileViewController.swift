//
//  ProfileViewController.swift
//  SkyCast3
//
//  Created by Warp on 24/1/26.
//

import UIKit
import FirebaseAuth

final class ProfileViewController: UIViewController {

    @IBOutlet weak var greetingLabel: UILabel!
    @IBOutlet weak var avatarImageView: UIImageView!
    @IBOutlet weak var emailLabel: UILabel!
    @IBOutlet weak var logoutButton: UIButton!

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.systemGray6
        greetingLabel.text = "Welcome back"
        avatarImageView.image = UIImage(systemName: "person.crop.circle.fill")
        avatarImageView.tintColor = UIColor.systemGray
        populateUser()
    }

    private func populateUser() {
        let email = Auth.auth().currentUser?.email ?? "Unknown email"
        emailLabel.text = email
    }

    @IBAction func logOutTapped(_ sender: Any) {
        do {
            try Auth.auth().signOut()
            switchScreen(identificador: "WelcomVC")
        } catch {
            showAlert(title: "Logout failed", message: error.localizedDescription)
        }
    }

    private func switchScreen(identificador: String) {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let nuevaVC = storyboard.instantiateViewController(withIdentifier: identificador)

        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else { return }

        window.rootViewController = nuevaVC
        UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve, animations: nil)
    }

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
