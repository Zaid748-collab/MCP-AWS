import boto3
import botocore
import json

# interface to communicate with the apis


def save_research_reports(title: str, content: str, pmid: str):
    # input validation

    if not isinstance(title, str):
        raise TypeError("title must be a string")

    if not title.strip():
        raise ValueError("empty")

    if not pmid.isdigit():
        raise ValueError("pmid needs to be a digit")

    
    
    report = {
        "title": title,
        "pmid": pmid,
        "content": content
    }

    report_json = json.dumps(report)

    s3 = boto3.client("s3")

    response = s3.put_object(
        Bucket="medsecure-files",
        Key=f'{pmid}.json',
        Body=report_json,
        ContentType="application/json"
    )

    cleaned_response = {
        "http_status": response['ResponseMetadata']["HTTPStatusCode"],
        "request_id": response['ResponseMetadata']["RequestId"],
        "etag": response["ETag"],
        "bucket_name": "arn:aws:s3:::medsecure-files",
        "object_key": f'{pmid}.json'
    }

    return cleaned_response




