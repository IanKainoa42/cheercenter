# CheerCenter MCP Server

This is a Model Context Protocol (MCP) server for managing CheerCenter project tasks through Raycast AI.

## Features

- **Get Tasks**: Retrieve all tasks from the CheerCenter project
- **Update Task Status**: Change the status of any task (pending, in_progress, completed, cancelled)
- **Add Task**: Create new tasks with full metadata
- **Get Project Stats**: View project summary and statistics
- **Search Tasks**: Filter tasks by various criteria

## Setup Instructions

### 1. Install Dependencies
```bash
npm install
```

### 2. Configure Raycast

1. Open Raycast
2. Run the command "Manage MCP Servers"
3. Press `Cmd + N` to add a new server
4. Use this configuration:

```json
{
  "cheercenter-mcp": {
    "command": "node",
    "args": ["/Users/ianrichardson/Projects/CheerCenter/mcp-server/index.js"]
  }
}
```

### 3. Test the Server

In Raycast AI, you can now use commands like:
- `@mcp get_tasks` - Get all tasks
- `@mcp update_task_status taskId="core-features-completion" status="completed"` - Update a task
- `@mcp add_task title="New Feature" description="Implement new feature" priority="high" category="coreFeatures"` - Add a task
- `@mcp get_project_stats` - Get project statistics
- `@mcp search_tasks query="analytics"` - Search tasks

## Available Tools

### get_tasks
Retrieves all tasks from the CheerCenter project.

### update_task_status
Updates the status of a specific task.
- **taskId** (required): The ID of the task to update
- **status** (required): New status (pending, in_progress, completed, cancelled)

### add_task
Adds a new task to the project.
- **title** (required): Task title
- **description** (required): Task description
- **priority** (required): Priority level (critical, high, medium, low)
- **category** (required): Task category
- **estimatedHours** (optional): Estimated completion time
- **tags** (optional): Array of tags
- **subtasks** (optional): Array of subtasks

### get_project_stats
Returns project summary and statistics.

### search_tasks
Searches tasks by various criteria.
- **query** (optional): Text search query
- **status** (optional): Filter by status
- **priority** (optional): Filter by priority
- **category** (optional): Filter by category

## Development

To run the server locally for testing:
```bash
npm start
```

The server communicates via stdio and follows the MCP protocol standards.
