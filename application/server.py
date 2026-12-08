from mcp.server.mcpserver import MCPServer
from workflow import research_workflow

mcp = MCPServer("Research_Paper_Search")

mcp.add_tool(research_workflow)

if __name__ == "__main__":
    mcp.run(transport="stdio")
