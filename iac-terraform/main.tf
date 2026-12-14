################## VPC ######################
resource "aws_vpc" "custom-vpc" {
  cidr_block = var.vpc-cidr
  
  tags = {
    Name = var.vpc-name
  }
}


############## Internet GateWay ###################
resource "aws_internet_gateway" "custom-igw" {
  vpc_id = aws_vpc.custom-vpc.id
  
  tags = {
    Name = "my-igw"
  }
}


############### Subnets ############################
resource "aws_subnet" "public-subnet-1" {
  vpc_id     = aws_vpc.custom-vpc.id
  cidr_block = "10.0.1.0/24"
  availability_zone = "us-east-1a"

  tags = {
    Name = "public-subenet-1"
  }
}

resource "aws_subnet" "public-subnet-2" {
  vpc_id     = aws_vpc.custom-vpc.id
  cidr_block = "10.0.2.0/24"
  availability_zone = "us-east-1b"


  tags = {
    Name = "public-subenet-2"
  }
}

resource "aws_subnet" "private-subnet-1" {
  vpc_id     = aws_vpc.custom-vpc.id
  cidr_block = "10.0.3.0/24"
  availability_zone = "us-east-1a"


  tags = {
    Name = "private-subenet-1"
  }
}

resource "aws_subnet" "private-subnet-2" {
  vpc_id     = aws_vpc.custom-vpc.id
  cidr_block = "10.0.4.0/24"
  availability_zone = "us-east-1b"

  tags = {
    Name = "private-subenet-2"
  }
}



################ Public Routetable ####################
resource "aws_route_table" "custom-public-rt" {
  vpc_id = aws_vpc.custom-vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.custom-igw.id
  }

  tags = {
    Name = "my-public-rt"
  }
}

resource "aws_route_table_association" "public-rt-as" {
  for_each = {
    public-subnet1 = aws_subnet.public-subnet-1.id,
    public-subnet2 = aws_subnet.public-subnet-2.id,
  }

  subnet_id      = each.value
  route_table_id = aws_route_table.custom-public-rt.id
}

##################### NAT Gateway #######################
resource "aws_eip" "eip" {
  domain   = "vpc"
}

resource "aws_nat_gateway" "custom-nat" {
  allocation_id = aws_eip.eip.id
  subnet_id     = aws_subnet.public-subnet-1.id

  tags = {
    Name = "my-nat-gtw"
  }
}


################### Private Routetables ########################
resource "aws_route_table" "custom-private-rt-1" {
  vpc_id = aws_vpc.custom-vpc.id
  
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_nat_gateway.custom-nat.id
  }

  tags = {
    Name = "Private-RT-1"
  }
}

resource "aws_route_table_association" "private-rt-1-as" {
  for_each = {
    private-subnet1 = aws_subnet.private-subnet-1.id,
    private-subnet2 = aws_subnet.private-subnet-2.id,
  }

  subnet_id      = each.value
  route_table_id = aws_route_table.custom-private-rt-1.id
}


############### EKS CLUSTER ROLE ###################
resource "aws_iam_role" "cluster" {
  name = "eks-cluster-example"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "sts:AssumeRole",
          "sts:TagSession"
        ]
        Effect = "Allow"
        Principal = {
          Service = "eks.amazonaws.com"
        }
      },
    ]
  })
}

resource "aws_iam_role_policy_attachment" "cluster_AmazonEKSClusterPolicy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
  role       = aws_iam_role.cluster.name
}

###################### EKS CLUSTER #######################
resource "aws_eks_cluster" "example" {
  name = var.eks-cluster

  access_config {
    authentication_mode = "API"
  }

  role_arn = aws_iam_role.cluster.arn
  version  = var.eks-cluster-version

  vpc_config {
    subnet_ids = [
      aws_subnet.private-subnet-1.id,
      aws_subnet.private-subnet-2.id,
    ]
  }
}

############### EKS NODE ROLE ###################
resource "aws_iam_role" "node" {
  name = "eks-cluster-example"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "sts:AssumeRole",
          "sts:TagSession"
        ]
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      },
    ]
  })
}

resource "aws_iam_role_policy_attachment" "AmazonEC2ContainerRegistryReadOnly" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  role       = aws_iam_role.node.name
}

resource "aws_iam_role_policy_attachment" "AmazonEKS_CNI_Policy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
  role       = aws_iam_role.node.name
}

resource "aws_iam_role_policy_attachment" "AmazonEKSWorkerNodePolicy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
  role       = aws_iam_role.node.name
}

resource "aws_iam_role_policy_attachment" "AmazonElasticContainerRegistryPublicReadOnly" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonElasticContainerRegistryPublicReadOnly"
  role       = aws_iam_role.node.name
}

################## EKS NODEGROUP ########################
resource "aws_eks_node_group" "example" {
  cluster_name    = aws_eks_cluster.example.name
  node_group_name = "general"
  node_role_arn   = aws_iam_role.node.arn

  subnet_ids = [
    aws_subnet.private-subnet-1.id,
    aws_subnet.private-subnet-2.id
  ]

  instance_types = ["t3.medium"]

  scaling_config {
    desired_size = 1
    max_size     = 2
    min_size     = 1
  }

  update_config {
    max_unavailable = 1
  }
}
