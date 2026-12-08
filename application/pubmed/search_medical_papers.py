import requests
import json
import xmltodict
from pprint import pprint
import re


def search_medical_papers(query: str, limit: int = 2, publication_type: str | None = None) -> list[str]:
    if publication_type is not None:
        query = f"{query} AND {publication_type}"
    url = f'https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=pubmed&term={query}&retmax={limit}&retmode=json'
    response = requests.get(url)
    data = response.json()
    id_list = (data["esearchresult"]["idlist"])
    return (list(id_list))
