//
//  AppDelegate.swift
//  LiftDays
//
//  Created by Shubham Naidu on 29/10/26.
//

import UIKit
import CoreData

@main
class AppDelegate: UIResponder, UIApplicationDelegate {



    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Override point for customization after application launch.
        return true
    }

    // MARK: UISceneSession Lifecycle

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        // Called when a new scene session is being created.
        // Use this method to select a configuration to create the new scene with.
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
        // Called when the user discards a scene session.
        // If any sessions were discarded while the application was not running, this will be called shortly after application:didFinishLaunchingWithOptions.
        // Use this method to release any resources that were specific to the discarded scenes, as they will not return.
    }

    // MARK: - Core Data stack

    /// Bump when the data model changes incompatibly; the local store is wiped once on next launch.
    private static let storeSchemaVersion = 2
    private static let storeSchemaVersionKey = "storeSchemaVersion"

    private(set) var storeLoadError: Error?

    lazy var persistentContainer: NSPersistentContainer = {
        let container = NSPersistentContainer(name: "LiftDays")
        let defaults = UserDefaults.standard
        if defaults.integer(forKey: Self.storeSchemaVersionKey) != Self.storeSchemaVersion,
           let url = container.persistentStoreDescriptions.first?.url {
            try? container.persistentStoreCoordinator.destroyPersistentStore(at: url, type: .sqlite)
            defaults.removeObject(forKey: "selectedProfileID")
            defaults.set(Self.storeSchemaVersion, forKey: Self.storeSchemaVersionKey)
        }
        container.loadPersistentStores { [weak self] _, error in
            if let error { self?.storeLoadError = error }
        }
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        return container
    }()

    // MARK: - Core Data Saving support

    func saveContext() {
        let context = persistentContainer.viewContext
        guard context.hasChanges else { return }
        do { try context.save() } catch { context.rollback() }
    }
}
