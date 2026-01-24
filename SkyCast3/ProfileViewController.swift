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
        configureBackgroundImage()
        greetingLabel.text = "Welcome back"
        avatarImageView.image = UIImage(systemName: "person.crop.circle.fill")
        avatarImageView.tintColor = UIColor.systemBlue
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
