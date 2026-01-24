//
//  ProfileViewController.swift
//  SkyCast3
//
//  Created by Warp on 24/1/26.
//

import UIKit
import FirebaseAuth

final class ProfileViewController: UIViewController {

    private let greetingLabel = UILabel()
    private let avatarImageView = UIImageView()
    private let emailLabel = UILabel()
    private let logoutButton = UIButton(type: .system)
    private let stackView = UIStackView()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.systemGray6
        setupUI()
        populateUser()
    }

    private func setupUI() {
        greetingLabel.text = "Welcome back"
        greetingLabel.font = UIFont.systemFont(ofSize: 24, weight: .bold)
        greetingLabel.textAlignment = .center
        greetingLabel.numberOfLines = 0

        avatarImageView.image = UIImage(systemName: "person.crop.circle.fill")
        avatarImageView.tintColor = UIColor.systemGray
        avatarImageView.contentMode = .scaleAspectFit
        avatarImageView.translatesAutoresizingMaskIntoConstraints = false

        emailLabel.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        emailLabel.textAlignment = .center
        emailLabel.numberOfLines = 2

        logoutButton.setTitle("Log out", for: .normal)
        logoutButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        logoutButton.addTarget(self, action: #selector(logOutTapped), for: .touchUpInside)

        stackView.axis = .vertical
        stackView.alignment = .center
        stackView.spacing = 16
        stackView.translatesAutoresizingMaskIntoConstraints = false

        stackView.addArrangedSubview(greetingLabel)
        stackView.addArrangedSubview(avatarImageView)
        stackView.addArrangedSubview(emailLabel)
        stackView.addArrangedSubview(logoutButton)

        view.addSubview(stackView)

        NSLayoutConstraint.activate([
            avatarImageView.widthAnchor.constraint(equalToConstant: 96),
            avatarImageView.heightAnchor.constraint(equalToConstant: 96),

            stackView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            stackView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
            stackView.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor)
        ])
    }

    private func populateUser() {
        let email = Auth.auth().currentUser?.email ?? "Unknown email"
        emailLabel.text = email
    }

    @objc private func logOutTapped() {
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
