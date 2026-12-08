from pubmed import *
from storage import *


def research_workflow(query: str, limit: int=5, publication_type: str=""):
    
    returned_pmid=search_medical_papers(query,limit,publication_type)

    if len(returned_pmid) == 0:
        return("There are no papers with this term")
    else:
        research_papers=get_paper_details(returned_pmid)

    upload_results = []

    for paper in research_papers:
        pmid=paper["pmid"]
        title=paper["title"]
        abstract=paper["abstract"]

        print(type(title))

        upload_paper=save_research_reports(title,abstract,pmid)
        upload_results.append(upload_paper)
        
    response={
    "query": query,
    "papers_found": len(returned_pmid),
    #"papers_saved": [for upload_papers ],
    "upload_results": upload_results
    }

    return response

