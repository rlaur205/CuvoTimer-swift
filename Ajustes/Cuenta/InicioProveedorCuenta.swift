import AuthenticationServices
import UIKit
#if canImport(GoogleSignIn)
import GoogleSignIn
#endif

@MainActor
final class InicioProveedorCuenta: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    static let shared = InicioProveedorCuenta()

    private var continuacion: CheckedContinuation<String, Error>?
    private var ventana: UIWindow?

    static func manejarURL(_ url: URL) {
        #if canImport(GoogleSignIn)
        _ = GIDSignIn.sharedInstance.handle(url)
        #endif
    }

    func autenticar(_ proveedor: ProveedorCuenta, nonce: String) async throws -> String {
        guard let ventana = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap(\.windows)
            .first(where: \.isKeyWindow) else { throw ErrorCuenta.configuracion }

        switch proveedor {
        case .apple:
            guard continuacion == nil else { throw ErrorCuenta.respuesta }
            self.ventana = ventana
            return try await withCheckedThrowingContinuation { continuacion in
                self.continuacion = continuacion
                let solicitud = ASAuthorizationAppleIDProvider().createRequest()
                solicitud.requestedScopes = [.email]
                solicitud.nonce = nonce
                let controller = ASAuthorizationController(authorizationRequests: [solicitud])
                controller.delegate = self
                controller.presentationContextProvider = self
                controller.performRequests()
            }
        case .google:
            #if canImport(GoogleSignIn)
            guard let clientID = Bundle.main.object(forInfoDictionaryKey: "GIDClientID") as? String,
                  !clientID.isEmpty, !clientID.contains("$("),
                  let controlador = ventana.rootViewController else { throw ErrorCuenta.configuracion }
            var superior = controlador
            while let presentado = superior.presentedViewController { superior = presentado }
            do {
                let resultado = try await GIDSignIn.sharedInstance.signIn(withPresenting: superior, hint: nil, additionalScopes: nil, nonce: nonce)
                guard let token = resultado.user.idToken?.tokenString else { throw ErrorCuenta.respuesta }
                return token
            } catch {
                let error = error as NSError
                if error.domain == kGIDSignInErrorDomain && error.code == -5 { throw ErrorCuenta.cancelado }
                throw error
            }
            #else
            throw ErrorCuenta.configuracion
            #endif
        }
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        ventana ?? ASPresentationAnchor()
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let credencial = authorization.credential as? ASAuthorizationAppleIDCredential,
              let datos = credencial.identityToken,
              let token = String(data: datos, encoding: .utf8) else {
            finalizar(.failure(ErrorCuenta.respuesta))
            return
        }
        finalizar(.success(token))
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        if let error = error as? ASAuthorizationError, error.code == .canceled {
            finalizar(.failure(ErrorCuenta.cancelado))
        } else {
            finalizar(.failure(error))
        }
    }

    private func finalizar(_ resultado: Result<String, Error>) {
        let pendiente = continuacion
        continuacion = nil
        ventana = nil
        pendiente?.resume(with: resultado)
    }
}
