public with sharing class AgentforceGovernanceController {

    public class ActionWrapper {
        @AuraEnabled public String id;
        @AuraEnabled public String name;
        @AuraEnabled public String type;
        @AuraEnabled public String targetName;
        @AuraEnabled public String description;
    }

    public class TopicWrapper {
        @AuraEnabled public String id;
        @AuraEnabled public String name;
        @AuraEnabled public String description;
        @AuraEnabled public List<ActionWrapper> actions;
    }

    public class AgentWrapper {
        @AuraEnabled public String id;
        @AuraEnabled public String name;
        @AuraEnabled public String description;
        @AuraEnabled public List<TopicWrapper> topics;
    }

    @AuraEnabled(cacheable=true)
    public static List<AgentWrapper> getAgentGovernanceData() {
        List<AgentWrapper> agents = new List<AgentWrapper>();

        Map<Id, GenAiPlannerDefinition> plannerMap = new Map<Id, GenAiPlannerDefinition>(
            [SELECT Id, DeveloperName, Description FROM GenAiPlannerDefinition WITH USER_MODE]
        );

        if (plannerMap.isEmpty()) {
            return agents;
        }

        Map<String, List<GenAiPluginDefinition>> plannerToPlugins = new Map<String, List<GenAiPluginDefinition>>();
        for (GenAiPluginDefinition plugin : [
            SELECT Id, DeveloperName, Description, PlannerId
            FROM GenAiPluginDefinition
            WHERE PlannerId IN :plannerMap.keySet()
            WITH USER_MODE
        ]) {
            String plannerId = plugin.PlannerId;
            if (!plannerToPlugins.containsKey(plannerId)) {
                plannerToPlugins.put(plannerId, new List<GenAiPluginDefinition>());
            }
            plannerToPlugins.get(plannerId).add(plugin);
        }

        Set<Id> allPluginIds = new Set<Id>();
        for (List<GenAiPluginDefinition> plugins : plannerToPlugins.values()) {
            for (GenAiPluginDefinition p : plugins) {
                allPluginIds.add(p.Id);
            }
        }

        Map<String, List<GenAiFunctionDefinition>> pluginToFunctions = new Map<String, List<GenAiFunctionDefinition>>();
        if (!allPluginIds.isEmpty()) {
            for (GenAiFunctionDefinition func : [
                SELECT Id, DeveloperName, Description, PluginId, InvocationTargetType, InvocationTarget, MasterLabel
                FROM GenAiFunctionDefinition
                WHERE PluginId IN :allPluginIds
                WITH USER_MODE
            ]) {
                String pluginId = func.PluginId;
                if (!pluginToFunctions.containsKey(pluginId)) {
                    pluginToFunctions.put(pluginId, new List<GenAiFunctionDefinition>());
                }
                pluginToFunctions.get(pluginId).add(func);
            }
        }

        for (GenAiPlannerDefinition planner : plannerMap.values()) {
            AgentWrapper agentWrap = new AgentWrapper();
            agentWrap.id = planner.Id;
            agentWrap.name = planner.DeveloperName;
            agentWrap.description = planner.Description;
            agentWrap.topics = new List<TopicWrapper>();

            List<GenAiPluginDefinition> plugins = plannerToPlugins.get(planner.Id);
            if (plugins != null) {
                for (GenAiPluginDefinition plugin : plugins) {
                    TopicWrapper topicWrap = new TopicWrapper();
                    topicWrap.id = plugin.Id;
                    topicWrap.name = plugin.DeveloperName;
                    topicWrap.description = plugin.Description;
                    topicWrap.actions = new List<ActionWrapper>();

                    List<GenAiFunctionDefinition> functions = pluginToFunctions.get(plugin.Id);
                    if (functions != null) {
                        for (GenAiFunctionDefinition func : functions) {
                            ActionWrapper actionWrap = new ActionWrapper();
                            actionWrap.id = func.Id;
                            actionWrap.name = func.MasterLabel != null ? func.MasterLabel : func.DeveloperName;
                            actionWrap.type = func.InvocationTargetType;
                            actionWrap.targetName = func.InvocationTarget;
                            actionWrap.description = func.Description;
                            topicWrap.actions.add(actionWrap);
                        }
                    }

                    agentWrap.topics.add(topicWrap);
                }
            }

            agents.add(agentWrap);
        }

        return agents;
    }
}
