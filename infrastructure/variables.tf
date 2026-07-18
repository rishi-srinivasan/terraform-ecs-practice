variable "region" {
  type        = string
  default     = "eu-central-1"
  description = "The AWS region to deploy resources"
}

variable "assume_role" {
  type        = string
  default     = "arn:aws:iam::947445993574:role/PersonalUser"
  description = "The IAM role to assume for AWS operations"
}
