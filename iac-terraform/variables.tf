variable "vpc-name" {
  default = "3-tier-architecture-vpc"
  type = string
  description = "VPC name tag"
}

variable "vpc-cidr" {
  default = "10.0.0.0/16"
  type = string
  description = "vpc cidr"
}

variable "eks-cluster" {
  default = "task-flow-app-eks-cluster"
  type = string
  description = "cluster-name"
}

variable "eks-cluster-version" {
  default = 1.35
  type = number
  description = "clusterversion"
}
