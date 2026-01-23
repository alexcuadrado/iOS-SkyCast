import UIKit
import ObjectiveC

private var imageTaskKey: UInt8 = 0
private var imageURLKey: UInt8 = 0

extension UIImageView {
    func setRemoteImage(from url: URL?, placeholder: UIImage? = nil) {
        cancelRemoteImageLoad()
        DispatchQueue.main.async { self.image = placeholder }
        guard let url else { return }

        objc_setAssociatedObject(self, &imageURLKey, url, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        let request = URLRequest(url: url, cachePolicy: .returnCacheDataElseLoad, timeoutInterval: 30)

        if let cached = URLCache.shared.cachedResponse(for: request),
           let cachedImage = UIImage(data: cached.data) {
            DispatchQueue.main.async { self.image = cachedImage }
            return
        }

        let task = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let self else { return }
            guard let data, let response, error == nil, let image = UIImage(data: data) else { return }
            let cached = CachedURLResponse(response: response, data: data)
            URLCache.shared.storeCachedResponse(cached, for: request)

            let currentURL = objc_getAssociatedObject(self, &imageURLKey) as? URL
            guard currentURL == url else { return }

            DispatchQueue.main.async {
                self.image = image
            }
        }

        objc_setAssociatedObject(self, &imageTaskKey, task, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        task.resume()
    }

    func cancelRemoteImageLoad() {
        if let task = objc_getAssociatedObject(self, &imageTaskKey) as? URLSessionDataTask {
            task.cancel()
        }
        objc_setAssociatedObject(self, &imageTaskKey, nil, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
}
