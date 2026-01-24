//
//  ProfileViewController.swift
//  SkyCast3
//
//  Created by Warp on 24/1/26.
//

import UIKit
import FirebaseAuth
import Security

final class ProfileViewController: UIViewController {

    @IBOutlet weak var greetingLabel: UILabel!
    @IBOutlet weak var avatarImageView: UIImageView!
    @IBOutlet weak var emailLabel: UILabel!
    @IBOutlet weak var logoutButton: UIButton!

    private let clearKeychainButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        configureBackgroundImage()
        greetingLabel.text = "Welcome back"
        avatarImageView.image = UIImage(systemName: "person.crop.circle.fill")
        avatarImageView.tintColor = UIColor.systemBlue
        avatarImageView.transform = CGAffineTransform(scaleX: 1.4, y: 1.4)
        configureClearKeychainButton()
        populateUser()
    }

    private func configureBackgroundImage() {
        let image = UIImage(named: "cloud") ?? UIImage(contentsOfFile: Bundle.main.path(forResource: "cloud", ofType: "png") ?? "")
        let backgroundImageView = UIImageView(image: image)
        backgroundImageView.contentMode = .scaleAspectFit
        backgroundImageView.translatesAutoresizingMaskIntoConstraints = false

        view.insertSubview(backgroundImageView, at: 0)

        NSLayoutConstraint.activate([
            backgroundImageView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            backgroundImageView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            backgroundImageView.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.7),
            backgroundImageView.heightAnchor.constraint(equalTo: view.heightAnchor, multiplier: 0.7)
        ])
    }

    private func populateUser() {
        let email = Auth.auth().currentUser?.email ?? "Unknown email"
        emailLabel.text = email
    }

    private func configureClearKeychainButton() {
        clearKeychainButton.setTitle("Clear Keychain", for: .normal)
        clearKeychainButton.setTitleColor(.systemRed, for: .normal)
        clearKeychainButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        clearKeychainButton.translatesAutoresizingMaskIntoConstraints = false
        clearKeychainButton.addTarget(self, action: #selector(clearKeychainTapped), for: .touchUpInside)

        view.addSubview(clearKeychainButton)

        NSLayoutConstraint.activate([
            clearKeychainButton.topAnchor.constraint(equalTo: logoutButton.bottomAnchor, constant: 12),
            clearKeychainButton.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])
    }

    @IBAction func logOutTapped(_ sender: Any) {
        do {
            try Auth.auth().signOut()
            switchScreen(identificador: "WelcomVC")
        } catch {
            showAlert(title: "Logout failed", message: error.localizedDescription)
        }
    }

    @objc private func clearKeychainTapped() {
        guard let email = Auth.auth().currentUser?.email else {
            showAlert(title: "No user", message: "No active user to clear credentials.")
            return
        }

        do {
            try deleteKeyChainItem(email: email)
            showAlert(title: "Keychain cleared", message: "Your saved credentials were removed.")
        } catch {
            if case KeychainError.unhandledError(let status) = error {
                let msg = SecCopyErrorMessageString(status, nil) as String? ?? "Unknown OSStatus"
                showAlert(title: "Keychain error", message: "\(msg) (\(status))")
            } else {
                showAlert(title: "Keychain error", message: "Couldn't remove your credentials.")
            }
        }
    }

    private func deleteKeyChainItem(email: String) throws {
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
