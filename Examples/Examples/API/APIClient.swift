//
//  APIClient.swift
//  Examples
//
//  Created by Hector.Huang on 2024/9/5.
//  Copyright © 2024 Airwallex. All rights reserved.
//

import Airwallex
import Foundation

protocol APIClient {
    func createPaymentIntent(request: PaymentIntentRequest, completion: @escaping (Result<AWXPaymentIntent, Error>) -> Void)
    
    func generateClientSecret(customerID: String, apiKey: String?, clientID: String?, completion: @escaping (Result<String, Error>) -> Void)
    
    func createCustomer(request: CustomerRequest, completion: @escaping (Result<Customer, Error>) -> Void)

    func retrievePaymentIntent(_ intentId: String) async throws -> PaymentIntent
}

extension APIClient {
    
    func createPaymentIntent(amount: Decimal = Decimal(string: ExamplesKeys.amount) ?? 0,
                             force3DS: Bool = false) async throws -> AWXPaymentIntent {
        let request = PaymentIntentRequest(
            amount: amount,
            currency: ExamplesKeys.currency,
            order: DemoDataSource.createOrder(),
            metadata: ["id": 1],
            //  If a returnURL is provided in payment_intents/confirm, it will override the one set in payment_intents/create
            returnUrl: ExamplesKeys.returnUrl,
            customerID: ExamplesKeys.customerId?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty,
            paymentMethodOptions: force3DS ? ["card": ["three_ds_action": "FORCE_3DS"]] : nil
        )
        
        let paymentIntent = try await withCheckedThrowingContinuation { continuation in
            createPaymentIntent(request: request) { continuation.resume(with: $0) }
        }
        return paymentIntent
    }
}

extension Airwallex {
    static var apiClient: APIClient {
        DirectAPIClient()
    }
}

@objc protocol CustomerFetchable {
    // swiftlint:disable:next function_parameter_count
    func createCustomer(
        firstName: String?,
        lastName: String?,
        email: String?,
        phoneNumber: String?,
        additionalInfo: [String: Any]?,
        metadata: [String: Int],
        apiKey: String?,
        clientID: String?,
        completion: @escaping (Customer?, Error?) -> Void
    )
}
