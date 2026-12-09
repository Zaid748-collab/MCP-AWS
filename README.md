# MedSecure — AI-Powered Medical Research Platform

**Project status: Phase 1 — initial proof of concept and AWS deployment groundwork (in development).**

MedSecure is a long-term personal engineering project combining medical research, backend development, cloud infrastructure and agentic AI. The initial version allows a user to search for medical research papers through natural-language prompts, retrieve and process the results from PubMed, and store them in AWS S3.

This is only the beginning of a much larger project. I deliberately started with a simple workflow to establish the foundations before introducing more complex backend systems, distributed cloud infrastructure, additional MCP tools and more advanced AI models.

# Stage 1 — Understanding NCBI server-side programs

I began by learning how to make successful requests to the NCBI Entrez E-utilities API. My initial research focused on ESearch, EFetch and ESummary, which provide different ways of accessing database records.

- **ESearch:** accepts a text query and returns matching unique identifiers (UIDs). In PubMed, these are PMIDs.
- **EFetch:** accepts UIDs and retrieves the corresponding records.
- **ESummary:** retrieves summary information for database records.
- **EInfo:** provides information about available databases and their search fields.

For this initial version, I focused on PubMed. Other Entrez databases, such as those containing gene information, may be integrated later.

### Search syntax

Search terms can be combined with field tags and Boolean operators (`AND`, `OR`, `NOT`):

```text
term1[field1] AND term2[field2] OR term3[field3]
```

Requests use the following base URL, with the relevant program name followed by `.fcgi`:

```text
https://eutils.ncbi.nlm.nih.gov/entrez/eutils/
```

Example EInfo endpoint:

```text
https://eutils.ncbi.nlm.nih.gov/entrez/eutils/einfo.fcgi
```

Example ESearch request:

```text
https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=pubmed&term=cancer
```

The `db` parameter selects the database, and `term` specifies the search query. Parameter names are lowercase; query values containing spaces should be URL-encoded (for example, using `+` for spaces in query parameters).

Other important parameters include:

- `retmax`: maximum number of records returned.
- `retmode`: response format, such as JSON or XML, where supported.
- `rettype`: type of report requested.

Example EFetch request structure:

```text
efetch.fcgi?db=database&id=uid1,uid2,uid3&rettype=report_type&retmode=data_mode
```

## Stage 2 — Python backend development

I developed three individual functions and combined them into a single research workflow. This separation makes it easier to test each function independently and extend the backend later.

I wrote these backend functions myself, using AI as an assistant when I could not resolve a problem independently.

### 1. `search_medical_papers()`

- **Purpose:** Search PubMed for research papers matching a query such as `cancer` or `gene therapy`.
- **Interface:**
  - Input: `query: str`, `limit: int`, `publication_type: str`.
  - Output: `list[str]` containing matching PMIDs.
- **Dependencies:** `requests`, PubMed ESearch API.
- **Processing logic:**
  - Construct an API request using the supplied parameters.
  - Send an HTTP GET request to PubMed.
  - Parse the JSON response.
  - Extract and return the paper IDs.

### 2. `get_paper_details()`

- **Purpose:** Retrieve detailed information about papers using their PMIDs. The API can provide titles, authors, abstracts and other metadata; the initial implementation extracts the PMID, title and abstract.
- **Interface:**
  - Input: a PMID or list of PMIDs.
  - Output: `list[dict]` containing processed paper details.
- **Dependencies:** `requests`, `xmltodict`, PubMed EFetch API.
- **Processing logic:**
  - Construct requests using the supplied PMIDs.
  - Retrieve research paper information in XML format.
  - Convert XML into Python dictionaries.
  - Extract, clean and format the relevant fields.
  - Return the processed research papers.

### 3. `save_research_reports()`

- **Purpose:** Store processed medical research reports as JSON objects in a predefined AWS S3 bucket.
- **Interface:**
  - Input: `title: str`, `content: str`, `pmid: str`.
  - Output: `dict` containing upload status and response metadata.
- **Dependencies:** `boto3`, `json`, AWS S3 and valid AWS credentials.
- **Processing logic:**
  - Validate the supplied parameters.
  - Construct a dictionary containing the research paper information.
  - Convert the dictionary into JSON.
  - Generate an object key using the PMID (`<PMID>.json`).
  - Upload the object to S3.
  - Return the HTTP status code, request ID, ETag, bucket identifier and object key.

### 4. `research_workflow()`

- **Purpose:** Combine the three functions into one workflow that retrieves and stores medical research papers based on a user's query. This is the main function exposed through MCP.
- **Interface:**
  - Input: `query: str`, `limit: int`, `publication_type: str`.
  - Output: `dict` containing the query, number of papers found and upload results for successful workflows.
- **Dependencies:** `search_medical_papers()`, `get_paper_details()`, `save_research_reports()`.
- **Processing logic:**
  - Search PubMed for matching PMIDs.
  - Check whether any papers were found.
  - Retrieve and process their details.
  - Iterate through the processed papers and upload each report to S3.
  - Collect and return the workflow results.

### Challenges faced during backend development

#### Inconsistent API responses and data handling

When developing `get_paper_details()`, I found that converting PubMed XML into Python dictionaries did not always produce the same data structure. Abstracts could be returned as strings, dictionaries or lists, and some papers had missing fields.

I used conditional statements and `isinstance()` to identify each data type and process it accordingly. This allowed me to normalise the information before passing it to the storage function.

#### API rate limiting

The initial implementation made separate HTTP requests for individual papers. During testing, I exceeded PubMed's rate limit, which caused the API to return a JSON error instead of the expected XML. This resulted in a parsing error and caused `research_workflow()` to fail.

As a temporary solution, I tested the workflow with a limit of two papers per execution. Planned improvements include:

- Batch retrieval of multiple papers in a single request.
- Request throttling to respect API limits.
- Exponential backoff for retryable failures.
- HTTP status and response validation before parsing.
- NCBI API key integration if additional request capacity is needed.

## Stage 3 — MCP server, Ollama and Goose

The next step was to expose `research_workflow()` through a custom Model Context Protocol (MCP) server, allowing an AI agent to call the Python backend.

The initial MCP server was intentionally simple:

```python
from mcp.server.mcpserver import MCPServer
from workflow import research_workflow

mcp = MCPServer("Research_Paper_Search")
mcp.add_tool(research_workflow)

if __name__ == "__main__":
    mcp.run(transport="stdio")
```

The server registers the research workflow as an MCP tool and uses standard input/output (STDIO) for communication with its client. The main guard prevents the server from automatically starting when the module is imported.

### MCP testing

I tested the server and its tool calling before connecting it to an AI agent. By supplying the required parameters directly, I confirmed that the tool could return structured results and successfully upload research papers to S3.

Example response from the initial test:

```json
{
  "query": "cancer",
  "papers_found": 1,
  "upload_results": [
    {
      "http_status": 200,
      "request_id": "YS9RVW6MRBPG7FQF",
      "etag": "\"bf76a641ef31ab3a5360ffb38e9d9027\"",
      "bucket_name": "arn:aws:s3:::medsecure-files",
      "object_key": "43147189.json"
    }
  ]
}
```

The HTTP status code indicates a successful upload. The request ID and ETag provide response metadata, and the object key follows the PMID-based naming convention.

### AI agent integration

I connected the MCP server to Goose so that users could execute the research workflow through natural-language prompts rather than manually calling Python functions.

#### Goose — AI agent

- An open-source AI agent that uses language models to understand instructions, select tools and execute tasks.
- Acts as the MCP client, discovering and executing tools exposed by my server.

#### Llama 3.2 — AI model

- An open-weight large language model developed by Meta that processes natural-language inputs and generates responses.
- Produces tool-call requests and arguments based on the user's query.

#### Ollama — inference runtime

- Downloads, manages and runs AI models locally.
- Provides an HTTP API through which Goose can communicate with the model.

### Component communication

```text
User prompt
    |
    v
Goose (MCP client) <---- HTTP/localhost ----> Ollama (Llama 3.2)
    |
    | STDIO
    v
MedSecure MCP server
    |
    v
research_workflow()
    |                     |
    v                     v
PubMed API             AWS S3
```

I configured Goose to use Ollama as its model provider and registered the MCP server as a STDIO extension, supplying the Python interpreter and the path to `server.py`. Goose launches the server as a subprocess and communicates with it without requiring a network port.

The local integration was tested successfully through Goose, including a workflow that retrieved and uploaded two research papers.

## Stage 4 — Moving to the cloud (AWS)

After successfully testing the application locally, I moved on to designing its AWS deployment. I chose Terraform to automate infrastructure provisioning, maintain configuration in version control and make future expansion easier.

### Infrastructure design

I organised the Terraform configuration around four main areas:

| Component | Configuration and reasoning |
| --- | --- |
| S3 | Research report storage, encryption, versioning, public access restrictions and an HTTPS-enforcing bucket policy. |
| IAM | EC2 role with least-privilege `s3:PutObject` permissions and an instance profile, avoiding static AWS credentials on EC2. |
| Networking | VPC, public subnet, internet gateway, route table and security group, with SSH restricted to my public IP address. |
| EC2 | Ubuntu instance with encrypted EBS storage, IMDSv2 and the required networking and IAM configuration. |

I used Terraform variables and outputs to pass resource attributes between modules dynamically, allowing Terraform to recognise dependencies without hardcoded resource IDs.

### Deployment automation

I developed a Bash script designed to run through EC2 user data. Its purpose is to automate the installation of Ollama, Llama 3.2, Goose and Python dependencies, clone my GitHub repository and configure the MCP extension.

For the initial deployment, I decided to keep all application components on a single EC2 instance. Goose communicates with Ollama through localhost and with the MCP server through STDIO, so additional service-to-service networking is unnecessary at this stage. This keeps infrastructure costs and complexity lower while I establish the foundations.

The Terraform and bootstrap configuration form the groundwork for the cloud deployment; full end-to-end verification on EC2 is still to be confirmed.

### Challenges faced

During Terraform development, I encountered errors involving resource attributes, data types, module outputs and relative file paths. Resolving these helped me understand Terraform module boundaries, dependency management and how to pass values between resources.

I also configured `.gitignore` to prevent locally generated and sensitive files, including Terraform state, SSH private keys and Python virtual environments, from being committed to GitHub.

## Future development — Beyond Phase 1

MedSecure is not intended to remain a simple PubMed retrieval tool. This first version gives me a working foundation that I can build on as my knowledge of software engineering, cloud systems and AI develops.

My longer-term plans include:

- **Backend engineering:** more advanced research workflows, additional data sources, asynchronous processing, caching, persistent metadata and stronger validation, error handling and automated testing.
- **Cloud engineering:** move towards independently deployable services where justified, private service-to-service networking, containerisation, CI/CD, monitoring, infrastructure security and performance testing.
- **MCP development:** expand the number and complexity of tools, introduce additional MCP servers where useful, explore Streamable HTTP for remote clients and implement appropriate authentication and authorisation.
- **AI engineering:** experiment with more capable models, improve tool-calling accuracy, benchmark inference performance and investigate retrieval-augmented generation (RAG) and more advanced agent orchestration.

These are planned extensions, not features that have already been implemented. I want to build the project incrementally, understanding and testing each component before increasing its complexity.

MedSecure is currently a medical literature research prototype, not a clinical diagnostic system or a replacement for professional medical advice.
