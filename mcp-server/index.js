#!/usr/bin/env node

import { Server } from '@modelcontextprotocol/sdk/server/index.js';
import { StdioServerTransport } from '@modelcontextprotocol/sdk/server/stdio.js';
import {
  CallToolRequestSchema,
  ListToolsRequestSchema,
} from '@modelcontextprotocol/sdk/types.js';
import fs from 'fs/promises';
import path from 'path';

class CheerCenterMCPServer {
  constructor() {
    this.server = new Server(
      {
        name: 'cheercenter-mcp-server',
        version: '1.0.0',
      },
      {
        capabilities: {
          tools: {},
        },
      }
    );

    this.setupToolHandlers();
    this.setupErrorHandling();
  }

  setupErrorHandling() {
    this.server.onerror = (error) => {
      console.error('[MCP Error]', error);
    };

    process.on('SIGINT', async () => {
      await this.server.close();
      process.exit(0);
    });
  }

  setupToolHandlers() {
    this.server.setRequestHandler(ListToolsRequestSchema, async () => {
      return {
        tools: [
          {
            name: 'get_tasks',
            description: 'Get all tasks from the CheerCenter project',
            inputSchema: {
              type: 'object',
              properties: {},
            },
          },
          {
            name: 'update_task_status',
            description: 'Update the status of a specific task',
            inputSchema: {
              type: 'object',
              properties: {
                taskId: {
                  type: 'string',
                  description: 'The ID of the task to update',
                },
                status: {
                  type: 'string',
                  enum: ['pending', 'in_progress', 'completed', 'cancelled'],
                  description: 'The new status for the task',
                },
              },
              required: ['taskId', 'status'],
            },
          },
          {
            name: 'add_task',
            description: 'Add a new task to the CheerCenter project',
            inputSchema: {
              type: 'object',
              properties: {
                title: {
                  type: 'string',
                  description: 'The title of the task',
                },
                description: {
                  type: 'string',
                  description: 'The description of the task',
                },
                priority: {
                  type: 'string',
                  enum: ['critical', 'high', 'medium', 'low'],
                  description: 'The priority level of the task',
                },
                category: {
                  type: 'string',
                  description: 'The category of the task',
                },
                estimatedHours: {
                  type: 'number',
                  description: 'Estimated hours to complete the task',
                },
                tags: {
                  type: 'array',
                  items: { type: 'string' },
                  description: 'Tags for the task',
                },
                subtasks: {
                  type: 'array',
                  items: { type: 'string' },
                  description: 'Subtasks for the task',
                },
              },
              required: ['title', 'description', 'priority', 'category'],
            },
          },
          {
            name: 'get_project_stats',
            description: 'Get project statistics and summary',
            inputSchema: {
              type: 'object',
              properties: {},
            },
          },
          {
            name: 'search_tasks',
            description: 'Search tasks by various criteria',
            inputSchema: {
              type: 'object',
              properties: {
                query: {
                  type: 'string',
                  description: 'Search query',
                },
                status: {
                  type: 'string',
                  enum: ['pending', 'in_progress', 'completed', 'cancelled'],
                  description: 'Filter by status',
                },
                priority: {
                  type: 'string',
                  enum: ['critical', 'high', 'medium', 'low'],
                  description: 'Filter by priority',
                },
                category: {
                  type: 'string',
                  description: 'Filter by category',
                },
              },
            },
          },
        ],
      };
    });

    this.server.setRequestHandler(CallToolRequestSchema, async (request) => {
      const { name, arguments: args } = request.params;

      try {
        switch (name) {
          case 'get_tasks':
            return await this.getTasks();
          case 'update_task_status':
            return await this.updateTaskStatus(args.taskId, args.status);
          case 'add_task':
            return await this.addTask(args);
          case 'get_project_stats':
            return await this.getProjectStats();
          case 'search_tasks':
            return await this.searchTasks(args);
          default:
            throw new Error(`Unknown tool: ${name}`);
        }
      } catch (error) {
        return {
          content: [
            {
              type: 'text',
              text: `Error: ${error.message}`,
            },
          ],
        };
      }
    });
  }

  async getTasks() {
    const tasksPath = path.join(process.cwd(), '..', 'cheercenter_tasks.json');
    const data = await fs.readFile(tasksPath, 'utf-8');
    const tasksData = JSON.parse(data);
    
    return {
      content: [
        {
          type: 'text',
          text: JSON.stringify(tasksData.tasks, null, 2),
        },
      ],
    };
  }

  async updateTaskStatus(taskId, status) {
    const tasksPath = path.join(process.cwd(), '..', 'cheercenter_tasks.json');
    const data = await fs.readFile(tasksPath, 'utf-8');
    const tasksData = JSON.parse(data);
    
    const task = tasksData.tasks.find(t => t.id === taskId);
    if (!task) {
      throw new Error(`Task with ID ${taskId} not found`);
    }
    
    task.status = status;
    
    await fs.writeFile(tasksPath, JSON.stringify(tasksData, null, 2));
    
    return {
      content: [
        {
          type: 'text',
          text: `Task "${task.title}" status updated to ${status}`,
        },
      ],
    };
  }

  async addTask(taskData) {
    const tasksPath = path.join(process.cwd(), '..', 'cheercenter_tasks.json');
    const data = await fs.readFile(tasksPath, 'utf-8');
    const tasksData = JSON.parse(data);
    
    const newTask = {
      id: `task-${Date.now()}`,
      title: taskData.title,
      description: taskData.description,
      priority: taskData.priority,
      category: taskData.category,
      status: 'pending',
      estimatedHours: taskData.estimatedHours || 0,
      tags: taskData.tags || [],
      subtasks: taskData.subtasks || [],
    };
    
    tasksData.tasks.push(newTask);
    
    // Update summary
    tasksData.summary.totalTasks += 1;
    tasksData.summary.totalEstimatedHours += newTask.estimatedHours;
    
    await fs.writeFile(tasksPath, JSON.stringify(tasksData, null, 2));
    
    return {
      content: [
        {
          type: 'text',
          text: `Task "${newTask.title}" added successfully with ID: ${newTask.id}`,
        },
      ],
    };
  }

  async getProjectStats() {
    const tasksPath = path.join(process.cwd(), '..', 'cheercenter_tasks.json');
    const data = await fs.readFile(tasksPath, 'utf-8');
    const tasksData = JSON.parse(data);
    
    return {
      content: [
        {
          type: 'text',
          text: JSON.stringify(tasksData.summary, null, 2),
        },
      ],
    };
  }

  async searchTasks(filters) {
    const tasksPath = path.join(process.cwd(), '..', 'cheercenter_tasks.json');
    const data = await fs.readFile(tasksPath, 'utf-8');
    const tasksData = JSON.parse(data);
    
    let filteredTasks = tasksData.tasks;
    
    if (filters.query) {
      const query = filters.query.toLowerCase();
      filteredTasks = filteredTasks.filter(task => 
        task.title.toLowerCase().includes(query) ||
        task.description.toLowerCase().includes(query) ||
        task.tags.some(tag => tag.toLowerCase().includes(query))
      );
    }
    
    if (filters.status) {
      filteredTasks = filteredTasks.filter(task => task.status === filters.status);
    }
    
    if (filters.priority) {
      filteredTasks = filteredTasks.filter(task => task.priority === filters.priority);
    }
    
    if (filters.category) {
      filteredTasks = filteredTasks.filter(task => task.category === filters.category);
    }
    
    return {
      content: [
        {
          type: 'text',
          text: JSON.stringify(filteredTasks, null, 2),
        },
      ],
    };
  }

  async run() {
    const transport = new StdioServerTransport();
    await this.server.connect(transport);
    console.error('CheerCenter MCP server running on stdio');
  }
}

const server = new CheerCenterMCPServer();
server.run().catch(console.error);
