//
//  DirectAPIClient.swift
//  Examples
//
//  Created by Hector.Huang on 2024/9/10.
//  Copyright © 2024 Airwallex. All rights reserved.
//

import Airwallex
import Foundation

/// Example-only API client that authenticates and calls Airwallex public APIs directly from the app.
///
/// - Important: Do not store API credentials (`apiKey`, `clientID`) or call Airwallex public APIs
///   directly from a production client app. In a real-world integration, your mobile app should
///   communicate with your own backend server, which securely handles authentication and creates
///   or retrieves resources (such as customers, payment intents, and client secrets) on your behalf.
class DirectAPIClient: APIClient {
    private let environment: AirwallexSDKMode

    init() {
        self.environment = Airwallex.mode()
        let client = MockAPIClient.shared()
        client.apiKey = ExamplesKeys.apiKey
        client.clientID = ExamplesKeys.clientId
        client.paymentBaseURL = Self.baseURL(for: environment)
    }
    
    init(apiKey: String?, clientID: String?, environment: AirwallexSDKMode = Airwallex.mode()) {
        self.environment = environment
        let client = MockAPIClient.shared()
        client.apiKey = apiKey
        client.clientID = clientID
        client.paymentBaseURL = Self.baseURL(for: environment)
    }

    private static func baseURL(for environment: AirwallexSDKMode) -> URL? {
        if environment == Airwallex.mode() {
            return nil
        }
        switch environment {
        case .productionMode:
            return URL(string: "https://api.airwallex.com/")
        case .stagingMode:
            return URL(string: "https://api-staging.airwallex.com/")
        case .previewMode, .demoMode:
            return URL(string: "https://api.sandbox.airwallex.com/")
        }
    }
    
    func createPaymentIntent(request: PaymentIntentRequest, completion: @escaping (Result<AWXPaymentIntent, Error>) -> Void) {
        let client = MockAPIClient.shared()
        client.paymentBaseURL = Self.baseURL(for: environment)
        client.createAuthenticationToken { error in
            if let error {
                completion(.failure(error))
            } else {
                client.createPaymentIntent(withParameters: request.dictionary) { intent, error in
                    if let intent {
                        completion(.success(intent))
                        return
                    }
                    if let error {
                        completion(.failure(error))
                    } else {
                        completion(.failure(NSError.airwallexError(localizedMessage: "Failed to create payment intent")))
                    }
                }
            }
        }
    }
    
    func generateClientSecret(customerID: String, apiKey: String?, clientID: String?, completion: @escaping (Result<String, Error>) -> Void) {
        let client = MockAPIClient.shared()
        client.apiKey = apiKey ?? ExamplesKeys.apiKey
        client.clientID = clientID ?? ExamplesKeys.clientId
        client.paymentBaseURL = Self.baseURL(for: environment)
        client.createAuthenticationToken { error in
            if let error {
                completion(.failure(error))
            } else {
                client.generateSecret(withCustomerId: customerID) { dict, error in
                    if let dict, let secret = dict["client_secret"] as? String {
                        completion(.success(secret))
                        return
                    }
                    if let error {
                        completion(.failure(error))
                    } else {
                        completion(.failure(NSError.airwallexError(localizedMessage: "Failed to generate client secret")))
                    }
                }
            }
        }
    }
    
    func createCustomer(request: CustomerRequest, completion: @escaping (Result<Customer, any Error>) -> Void) {
        let client = MockAPIClient.shared()
        client.paymentBaseURL = Self.baseURL(for: environment)
        client.createAuthenticationToken { error in
            if let error {
                completion(.failure(error))
            } else {
                client.createCustomer(withParameters: request.dictionary) { dict, error in
                    if let dict, let customerID = dict["id"] as? String {
                        completion(.success(Customer(id: customerID)))
                        return
                    }
                    if let error {
                        completion(.failure(error))
                    } else {
                        completion(.failure(NSError.airwallexError(localizedMessage: "Failed to create Customer")))
                    }
                }
            }
        }
    }

    func retrievePaymentIntent(_ intentId: String) async throws -> PaymentIntent {
        // Make async request
        let path = "api/v1/pa/payment_intents/\(intentId)"
        let baseURL = Self.baseURL(for: environment) ?? Airwallex.defaultBaseURL()
        let requestURL = URL(string: path, relativeTo: baseURL)!
        var request = URLRequest(url: requestURL)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Airwallex-iOS-SDK", forHTTPHeaderField: "User-Agent")
        if let clientSecret = AWXAPIClientConfiguration.shared().clientSecret {
            request.setValue(clientSecret, forHTTPHeaderField: "client-secret")
        }

        let (data, response) = try await URLSession.shared.data(for: request)

        // Check HTTP status code
        guard let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode) else {
            // Try to extract error message from response
            if let responseDict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let errorMessage = responseDict["message"] as? String {
                throw NSError(
                    domain: "com.airwallex.paymentacceptance",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: errorMessage]
                )
            }
            throw NSError.airwallexError(localizedMessage: "Invalid response from server")
        }

        // Decode using Decodable
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(PaymentIntent.self, from: data)
    }
}

extension DirectAPIClient: CustomerFetchable {
    // swiftlint:disable:next function_parameter_count
    func createCustomer(firstName: String?, lastName: String?, email: String?, phoneNumber: String?, additionalInfo: [String: Any]?, metadata: [String: Int], apiKey: String?, clientID: String?, completion: @escaping (Customer?, (any Error)?) -> Void) {
        createCustomer(request: CustomerRequest(firstName: firstName, lastName: lastName, email: email, phoneNumber: phoneNumber, additionalInfo: additionalInfo, metadata: metadata)) { result in
            switch result {
            case .success(let customer):
                completion(customer, nil)
            case .failure(let error):
                completion(nil, error)
            }
        }
    }
}
