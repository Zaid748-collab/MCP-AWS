output "medsecure-bucket-name" {
  value = aws_s3_bucket.medsecure-files-tf.id

}

output "medsecure-bucket-arn" {
  value = aws_s3_bucket.medsecure-files-tf.arn

}
