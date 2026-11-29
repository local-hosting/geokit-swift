#if os(iOS) || os(visionOS)

import CoreLocation
import Foundation
import GeoKitContract
import GeoKitUI
import MapboxMaps
import UIKit

/// Fetches a flat map image from the Mapbox Static Images API over HTTP.
///
/// Back/fan cards use this path so they never run the GPU ``Snapshotter`` and therefore
/// never contend with the live Metal map on the front card. Venue pins are composited
/// client-side after the HTTP fetch so collapsed posters match the live surface.
enum GeoKitMapboxStaticImageService {
    private static let maxDimension = 1280
    /// Mapbox Static Images URL suffix — actual pixel size is this factor times width×height.
    private static let urlRetinaScale: CGFloat = 2

    enum CaptureError: Error, CustomStringConvertible {
        case invalidSize(CGSize)
        case missingAccessToken
        case invalidStyleURI(String)
        case urlConstruction
        case httpError(Int)
        case imageDecoding
        case blankPlate

        var description: String {
            switch self {
            case .invalidSize(let s): "invalid capture size \(s)"
            case .missingAccessToken: "Mapbox access token is empty — set MapboxOptions.accessToken or MBXAccessToken in Info.plist"
            case .invalidStyleURI(let uri): "could not parse Mapbox style URI: \(uri)"
            case .urlConstruction: "failed to construct Static Images API URL"
            case .httpError(let code): "Mapbox Static Images API returned HTTP \(code)"
            case .imageDecoding: "response data could not be decoded as UIImage"
            case .blankPlate: "Mapbox Static Images API returned a uniform blank plate"
            }
        }
    }

    static func capture(request: MapContentRequest, size: CGSize) async throws -> UIImage {
        guard size.width >= 1, size.height >= 1 else {
            throw CaptureError.invalidSize(size)
        }
        let token = accessToken()
        guard !token.isEmpty else {
            throw CaptureError.missingAccessToken
        }
        guard let style = StyleReference(styleURI: request.mapStyleURI) else {
            throw CaptureError.invalidStyleURI(request.mapStyleURI)
        }

        let frame = MapboxStaticImageCameraLimits.clamped(
            forStaticImages: MapCameraFrameResolver.resolve(for: request)
        )
        let center = CLLocationCoordinate2D(latitude: frame.centerLatitude, longitude: frame.centerLongitude)
        let zoom = frame.zoom
        let bearing = frame.bearing
        let pitch = frame.pitch

        let displayScale = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.screen.nativeScale ?? UIScreen.main.scale
        let width = min(
            max(Int(ceil(size.width * displayScale / urlRetinaScale)), 1),
            maxDimension
        )
        let height = min(
            max(Int(ceil(size.height * displayScale / urlRetinaScale)), 1),
            maxDimension
        )

        let camera = String(
            format: "%.6f,%.6f,%.2f,%.2f,%.2f",
            center.longitude, center.latitude, zoom, bearing, pitch
        )

        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.mapbox.com"
        components.path = "/styles/v1/\(style.username)/\(style.styleId)/static/\(camera)/\(width)x\(height)@2x"
        components.queryItems = [
            URLQueryItem(name: "access_token", value: token),
            URLQueryItem(name: "attribution", value: "false"),
            URLQueryItem(name: "logo", value: "false")
        ]
        guard let url = components.url else {
            throw CaptureError.urlConstruction
        }
        let styleId = style.styleId
        let requestId = request.id

        // Never reuse a cached blank plate — Mapbox can 200 a uniform gray for a miss, and
        // URLSession would then serve that forever for the same camera URL (~15ms "retries").
        var urlRequest = URLRequest(url: url)
        urlRequest.cachePolicy = .reloadIgnoringLocalCacheData
        let (data, response) = try await URLSession.shared.data(for: urlRequest)
        let status = (response as? HTTPURLResponse)?.statusCode ?? -1
        guard (200..<300).contains(status) else {
            throw CaptureError.httpError(status)
        }
        // Decode + plate check off the main actor — MainActor warmers await this during settle.
        let resolvedFrame = MapCameraFrameResolver.resolve(for: request)
        let image: UIImage = try await Task.detached(priority: .utility) {
            guard let decoded = UIImage(data: data) else {
                throw CaptureError.imageDecoding
            }
            let normalized = GeoKitMapSnapshotContentPolicy.normalizedDisplayBitmap(decoded)
            let accepted = GeoKitMapboxStaticImageValidator.hasVisibleMapContent(normalized)
            guard accepted else {
                throw CaptureError.blankPlate
            }
            guard !request.pins.isEmpty else { return normalized }
            return GeoKitSnapshotPinDraw.composite(
                baseImage: normalized,
                pins: request.pins,
                pointForCoordinate: { coordinate in
                    GeoKitMapboxStaticImagePinProjection.pointForCoordinate(
                        coordinate,
                        frame: resolvedFrame,
                        imageSize: normalized.size
                    )
                },
                selectedPinId: request.selectedPinId,
                zoom: resolvedFrame.zoom,
                renderPinImages: false
            )
        }.value
        return image
    }

    private static func resolvedCenter(for request: MapContentRequest) -> CLLocationCoordinate2D {
        if let frame = request.cameraFrame {
            return CLLocationCoordinate2D(latitude: frame.centerLatitude, longitude: frame.centerLongitude)
        }
        if let first = request.pins.first {
            return CLLocationCoordinate2D(latitude: first.latitude, longitude: first.longitude)
        }
        return CLLocationCoordinate2D(latitude: 0, longitude: 0)
    }

    private static func accessToken() -> String {
        let token = MapboxOptions.accessToken
        if !token.isEmpty { return token }
        return (Bundle.main.object(forInfoDictionaryKey: "MBXAccessToken") as? String) ?? ""
    }

    private struct StyleReference {
        let username: String
        let styleId: String

        init?(styleURI: String) {
            var path = styleURI
            let prefix = "mapbox://styles/"
            if path.hasPrefix(prefix) {
                path.removeFirst(prefix.count)
            }
            let parts = path.split(separator: "/").map(String.init)
            guard parts.count >= 2 else { return nil }
            username = parts[0]
            styleId = parts[1]
        }
    }
}
#endif
