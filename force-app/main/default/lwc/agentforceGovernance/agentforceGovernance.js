import { LightningElement, track, wire } from 'lwc';
import getAgentGovernanceData from '@salesforce/apex/AgentforceGovernanceController.getAgentGovernanceData';

const COLUMNS = [
    { label: 'Name', fieldName: 'name', type: 'text' },
    { label: 'Type', fieldName: 'nodeType', type: 'text', initialWidth: 120 },
    { label: 'Action Type', fieldName: 'actionType', type: 'text', initialWidth: 150 },
    { label: 'Description', fieldName: 'description', type: 'text', wrapText: true }
];

export default class AgentforceGovernance extends LightningElement {
    @track treeData = [];
    @track expandedRows = [];
    @track isLoading = true;
    @track hasError = false;
    @track errorMessage = '';

    columns = COLUMNS;

    @wire(getAgentGovernanceData)
    wiredData({ error, data }) {
        this.isLoading = false;
        if (data) {
            this.treeData = this._buildTreeData(data);
            this.expandedRows = this._collectAgentIds(data);
            this.hasError = false;
        } else if (error) {
            this.hasError = true;
            this.errorMessage =
                (error.body && error.body.message) || 'An unexpected error occurred loading governance data.';
        }
    }

    get hasData() {
        return this.treeData && this.treeData.length > 0;
    }

    get agentCount() {
        return this.treeData ? this.treeData.length : 0;
    }

    _buildTreeData(agents) {
        return agents.map((agent) => {
            const agentRow = {
                id: agent.id,
                name: agent.name,
                nodeType: 'Agent',
                actionType: '',
                description: agent.description || '',
                _children: []
            };

            if (agent.topics && agent.topics.length > 0) {
                agentRow._children = agent.topics.map((topic) => {
                    const topicRow = {
                        id: topic.id,
                        name: topic.name,
                        nodeType: 'Topic',
                        actionType: '',
                        description: topic.description || '',
                        _children: []
                    };

                    if (topic.actions && topic.actions.length > 0) {
                        topicRow._children = topic.actions.map((action) => ({
                            id: action.id,
                            name: action.name,
                            nodeType: 'Action',
                            actionType: this._formatActionType(action.type),
                            description: action.description || ''
                        }));
                    }

                    return topicRow;
                });
            }

            return agentRow;
        });
    }

    _collectAgentIds(agents) {
        return agents.map((a) => a.id);
    }

    _formatActionType(type) {
        if (!type) return '';
        const typeMap = {
            apex: 'Apex Class',
            flow: 'Flow',
            promptTemplate: 'Prompt Template',
            externalService: 'External Service',
            standardInvocable: 'Standard Invocable'
        };
        return typeMap[type] || type;
    }
}
