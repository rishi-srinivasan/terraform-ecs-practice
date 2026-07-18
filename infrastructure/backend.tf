terraform {
  backend "s3" {
    bucket = "aws-tf-state-lockfile-personal-user-947445993574"
    key    = "terraform.tfstate"
    region = "eu-central-1"

    assume_role = {
      role_arn = "arn:aws:iam::947445993574:role/PersonalUser"
    }

    encrypt = true

    # Native S3 locking
    use_lockfile = true
  }
}
