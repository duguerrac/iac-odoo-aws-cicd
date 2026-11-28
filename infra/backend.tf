# El bucket se pasa al hacer init (lo crea bootstrap/):
#   terraform init -backend-config="bucket=<state_bucket>"
terraform {
  backend "s3" {
    key            = "odoo-cicd/terraform.tfstate"
    region         = "us-east-2"
    dynamodb_table = "odoo-cicd-tflock"
    encrypt        = true
  }
}
