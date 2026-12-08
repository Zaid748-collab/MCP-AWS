import requests
import json
import xmltodict
from pprint import pprint
import re


def get_paper_details(pmid):

    if not isinstance(pmid, list):
        pmid = [pmid]

    final_papers = []

    for i in pmid:

        url = f'https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pubmed&id={i}&rettype=abstract&retmode=xml'

        response = requests.get(url)

        print(response.content)

        # normalising data
        data = xmltodict.parse(response.content, force_list=("PubmedArticle",))

        # accessing values

        for paper in data["PubmedArticleSet"]["PubmedArticle"]:
            extracted_text = []
            uid = paper["MedlineCitation"]["PMID"]["#text"]
            title = paper["MedlineCitation"]["Article"]["ArticleTitle"]

            abstract_check = paper["MedlineCitation"]["Article"]

            if "Abstract" not in abstract_check:
                extracted_text.append("No abstract found")
            else:
                abstract_text_unclean = paper["MedlineCitation"]["Article"]["Abstract"]["AbstractText"]

                if isinstance(abstract_text_unclean, str):
                    extracted_text.append(abstract_text_unclean)

                elif isinstance(abstract_text_unclean, list):
                    for section in abstract_text_unclean:

                        if isinstance(section, str):
                            extracted_text.append(section)

                        elif isinstance(section, dict):
                            extracted_text.append(section["#text"])

                elif isinstance(abstract_text_unclean, dict):
                    extracted_text.append(abstract_text_unclean["#text"])

            papers_dict = {
                "pmid": uid,
                "title": title,
                "abstract": "\n\n".join(extracted_text)
            }

            final_papers.append(papers_dict)

    return final_papers
