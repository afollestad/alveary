import AgentCLIKit
import XCTest

@testable import Alveary

private let mappedHostToolServer = AgentHostToolServerMetadata(
    name: "alveary_host",
    title: "Alveary",
    instructions: "Use tools only for explicit scheduling requests."
)
private let mappedHostTool = AgentHostToolDefinition(
    name: "list_scheduled_tasks",
    description: "Lists scheduled tasks.",
    inputSchema: .object(["type": .string("object")])
)

@MainActor
final class AppComponentTests: XCTestCase {
    func testContainerScopedServicesReturnStableInstances() throws {
        let component = AppDI.makeTestComponent(isStoredInMemoryOnly: true)

        XCTAssertTrue(component.modelContext === component.modelContext)
        XCTAssertTrue(component.modelContainer === component.modelContainer)
        assertSameInstance(component.settingsService, component.settingsService)
        assertSameInstance(component.shellRunner, component.shellRunner)
        assertSameInstance(component.sessionManager, component.sessionManager)
        XCTAssertTrue(component.notificationRouter === component.notificationRouter)
        assertSameInstance(component.notificationManager, component.notificationManager)
        assertSameInstance(component.appUpdateManager, component.appUpdateManager)
        assertSameInstance(component.agentRegistry, component.agentRegistry)
        assertSameInstance(component.harnessRegistry, component.harnessRegistry)
        assertSameInstance(component.harnessDetectionService, component.harnessDetectionService)
        assertSameInstance(component.keepAwakeService, component.keepAwakeService)
        assertAgentCLIKitServicesAreAppScoped(component)
        assertSameInstance(component.claudeApprovalPersistenceStore, component.claudeApprovalPersistenceStore)
        assertSameInstance(component.executablePathResolver, component.executablePathResolver)
        assertSameInstance(component.gitService, component.gitService)
        assertSameInstance(component.gitHubCLIService, component.gitHubCLIService)
        assertSameInstance(component.pullRequestsService, component.pullRequestsService)
        assertSameInstance(component.gitHubAvatarLoader, component.gitHubAvatarLoader)
        assertSameInstance(component.pullRequestsListCache, component.pullRequestsListCache)
        assertSameInstance(component.skillsService, component.skillsService)
        assertSameInstance(component.mcpService, component.mcpService)
        assertSameInstance(component.voiceInputService, component.voiceInputService)
        XCTAssertTrue(component.voiceInputLifecycleController === component.voiceInputLifecycleController)
        assertSameInstance(component.voiceInputLifecycleController.service, component.voiceInputService)

        let agentsManager = try XCTUnwrap(component.agentsManager as? DefaultAgentsManager)
        let runtimeStore = try XCTUnwrap(component.conversationRuntimeStore as? DefaultAgentsManager)
        XCTAssertTrue(component.defaultAgentsManager === agentsManager)
        XCTAssertTrue(component.defaultAgentsManager === runtimeStore)
        assertSameInstance(component.agentOneShotPromptService, component.agentOneShotPromptService)
        assertSameInstance(component.conversationControllerRegistry, component.conversationControllerRegistry)
        assertSameInstance(component.onboardingDependencyService, component.onboardingDependencyService)
        _ = component.appUpdateReleaseClient
        _ = component.appVersionProvider
        _ = component.agentEnvironmentBuilder
        _ = component.harnessSetupService
        _ = component.contextWindowCache
        _ = component.agentCLIKitShellRunner
        _ = component.agentCLIKitHarnessDetector
        _ = component.agentCLIKitHarnessSetup
        _ = component.agentCLIKitCodexHarnessSetup
        _ = component.agentCLIKitHostAdapter
        _ = component.agentCLIKitHostServices
        _ = component.worktreeManager
        _ = component.fileListManager
        _ = component.diffWorkspaceStore
    }

    func testScheduledTaskServicesAreAppScopedAndIdleWhenResolved() {
        let component = AppDI.makeTestComponent(isStoredInMemoryOnly: true)

        XCTAssertTrue(component.scheduledTaskHostToolService === component.scheduledTaskHostToolService)
        XCTAssertTrue(component.hostToolDispatcher === component.hostToolDispatcher)
        _ = component.hostToolHandling
        XCTAssertTrue(component.scheduledTaskMutationService === component.scheduledTaskMutationService)
        XCTAssertTrue(
            component.scheduledTaskDefinitionFailureNotifier === component.scheduledTaskDefinitionFailureNotifier
        )
        _ = component.scheduledTaskRecoveryReadinessValidator
        XCTAssertTrue(component.scheduledTaskSchedulerEngine === component.scheduledTaskSchedulerEngine)
        XCTAssertTrue(component.scheduledTaskRootLock === component.scheduledTaskRootLock)
        assertSameInstance(component.scheduledTaskRunMaterializer, component.scheduledTaskRunMaterializer)
        assertSameInstance(component.scheduledTaskRunExecutor, component.scheduledTaskRunExecutor)
        XCTAssertTrue(component.scheduledTaskRunRecoveryCoordinator === component.scheduledTaskRunRecoveryCoordinator)
        XCTAssertTrue(component.scheduledTaskSchedulerCoordinator === component.scheduledTaskSchedulerCoordinator)
        XCTAssertTrue(component.scheduledTaskSchedulerCoordinator.activeRunIDs.isEmpty)
        XCTAssertTrue(component.scheduledTaskLifecycleCoordinator === component.scheduledTaskLifecycleCoordinator)
        XCTAssertNil(component.scheduledTaskLifecycleCoordinator.scheduledDeadline)
    }

    func testAgentCLIKitHarnessRegistryUsesAdapterSetDefinitions() async {
        let component = AppDI.makeTestComponent(isStoredInMemoryOnly: true)

        let adapterSetIDs = component.agentCLIKitHarnessAdapterSet.definitions.map(\.id.rawValue)
        let registryIDs = await component.agentCLIKitHarnessRegistry.allDefinitions().map(\.id.rawValue)

        XCTAssertEqual(registryIDs, adapterSetIDs)
    }

    func testAgentCLIKitCodexAdapterUsesSharedSessionApprovalStore() throws {
        let component = AppDI.makeTestComponent(isStoredInMemoryOnly: true)
        let approvalStore = try XCTUnwrap(
            component.agentCLIKitCodexHarnessConfiguration.sessionApprovalPolicyStore as? AgentCLIKitClaudeApprovalStoreAdapter
        )

        XCTAssertTrue(approvalStore === component.agentCLIKitClaudeApprovalPolicyStore)
    }

    func testAgentCLIKitCodexAppServerPathReachesHomebrewNode() throws {
        let component = AppDI.makeTestComponent(isStoredInMemoryOnly: true)
        let path = try XCTUnwrap(component.agentCLIKitCodexHarnessConfiguration.environment["PATH"])

        XCTAssertTrue(path.split(separator: ":").contains("/opt/homebrew/bin"))
    }

    func testAgentCLIKitHostAdapterMapsSpawnConfig() throws {
        let adapter = AgentCLIKitHostAdapter()
        let config = try adapter.spawnConfig(from: AgentSpawnConfig(
            harnessId: "claude",
            workingDirectory: "/tmp/project",
            permissionMode: "bypassPermissions",
            planModeEnabled: true,
            model: "sonnet",
            effort: "high",
            reasoningSummaryMode: .auto,
            speedMode: .fast,
            initialPrompt: "Start",
            additionalWorkspaceRoots: ["/tmp/granted"],
            hostToolServer: mappedHostToolServer,
            hostTools: [mappedHostTool],
            integrationIsolation: .nativeIntegrations
        ))

        XCTAssertEqual(config.harnessId.rawValue, "claude")
        XCTAssertEqual(config.workingDirectory.path, "/tmp/project")
        XCTAssertEqual(config.permissionMode, "bypassPermissions")
        XCTAssertEqual(config.collaborationMode, .plan)
        XCTAssertEqual(config.model, "sonnet")
        XCTAssertEqual(config.effort, "high")
        XCTAssertEqual(config.reasoningSummaryMode, .auto)
        XCTAssertEqual(config.speedMode?.rawValue, "fast")
        XCTAssertEqual(config.initialPrompt, "Start")
        XCTAssertEqual(config.additionalWorkspaceRoots.map(\.path), ["/tmp/granted"])
        XCTAssertEqual(config.hostToolServer, mappedHostToolServer)
        XCTAssertEqual(config.hostTools, [mappedHostTool])
        XCTAssertEqual(config.integrationIsolation, .nativeIntegrations)
    }

    func testAgentCLIKitHostAdapterAcceptsCodexHarness() throws {
        let adapter = AgentCLIKitHostAdapter()

        let config = try adapter.spawnConfig(from: AgentSpawnConfig(
            harnessId: "codex",
            workingDirectory: "/tmp/project",
            permissionMode: "on-request",
            model: nil,
            effort: "high",
            initialPrompt: nil,
            additionalWorkspaceRoots: ["/tmp/granted"]
        ))

        XCTAssertEqual(config.harnessId.rawValue, "codex")
        XCTAssertEqual(config.permissionMode, "on-request")
        XCTAssertEqual(config.effort, "high")
        XCTAssertEqual(config.additionalWorkspaceRoots.map(\.path), ["/tmp/granted"])
    }

    func testAgentCLIKitHostAdapterRejectsUnsupportedHarness() {
        let adapter = AgentCLIKitHostAdapter()

        XCTAssertThrowsError(try adapter.spawnConfig(from: AgentSpawnConfig(
            harnessId: "unknown",
            workingDirectory: "/tmp/project",
            permissionMode: nil,
            model: nil,
            effort: nil,
            initialPrompt: nil
        ))) { error in
            XCTAssertEqual(error as? AgentCLIKitHostAdapterError, .unsupportedHarness("unknown"))
        }
    }

    private func assertAgentCLIKitServicesAreAppScoped(_ component: AppComponent) {
        assertSameInstance(component.agentCLIKitRuntime, component.agentCLIKitRuntime)
        assertSameInstance(component.agentCLIKitSessionStore, component.agentCLIKitSessionStore)
        assertSameInstance(component.agentCLIKitInteractionStore, component.agentCLIKitInteractionStore)
        assertSameInstance(component.agentCLIKitApprovalPolicyStore, component.agentCLIKitApprovalPolicyStore)
        assertSameInstance(component.agentCLIKitClaudeApprovalPolicyStore, component.agentCLIKitClaudeApprovalPolicyStore)
        XCTAssertEqual(component.agentCLIKitHarnessAdapterSet.definitions.map(\.id.rawValue), ["claude", "codex", "opencode"])
        _ = component.agentCLIKitOneShotPromptRunner
        assertSameInstance(component.agentCLIKitClaudeConfigStore, component.agentCLIKitClaudeConfigStore)
        assertSameInstance(component.agentCLIKitCodexConfigStore, component.agentCLIKitCodexConfigStore)
        assertSameInstance(component.agentCLIKitOpenCodeConfigStore, component.agentCLIKitOpenCodeConfigStore)
        assertSameInstance(component.agentCLIKitOpenCodeDiscoveryProbe, component.agentCLIKitOpenCodeDiscoveryProbe)
        assertSameInstance(component.agentCLIKitHarnessRegistry, component.agentCLIKitHarnessRegistry)
        _ = component.agentCLIKitProjectTrustService
        _ = component.agentCLIKitHarnessDiscoveryService
        // The decorator is only worth anything shared: a per-resolution instance would give every
        // injection site its own empty cache, silently restoring the per-thread-creation probe.
        XCTAssertTrue(component.cachedAgentHarnessDiscoveryService === component.cachedAgentHarnessDiscoveryService)
        assertSameInstance(component.agentCLIKitContextWindowCache, component.agentCLIKitContextWindowCache)
    }

    private func assertSameInstance<T>(
        _ first: T,
        _ second: T,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue((first as AnyObject) === (second as AnyObject), file: file, line: line)
    }

}
