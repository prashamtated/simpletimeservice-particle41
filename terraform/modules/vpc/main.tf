###############################################################################
# VPC module
#
# Creates:
#   * one VPC
#   * one public subnet and one private subnet per AZ listed in var.azs
#   * one Internet Gateway (for the public subnets)
#   * one NAT Gateway in the first public subnet (keeps cost low;
#     set var.one_nat_per_az = true for HA deployments)
#   * Route tables wired up correctly
#
# All compute resources for the application must land in the *private* subnets;
# the ALB lives in the *public* subnets.
###############################################################################

locals {
  tags = merge(
    {
      Project   = var.project
      ManagedBy = "Terraform"
    },
    var.tags,
  )
  az_count     = length(var.azs)
  nat_gw_count = var.one_nat_per_az ? local.az_count : 1
}

resource "aws_vpc" "this" {
  cidr_block           = var.cidr_block
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(local.tags, { Name = "${var.project}-vpc" })
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = merge(local.tags, { Name = "${var.project}-igw" })
}

# ---------------------------- Public subnets ---------------------------------
resource "aws_subnet" "public" {
  count                   = local.az_count
  vpc_id                  = aws_vpc.this.id
  cidr_block              = cidrsubnet(var.cidr_block, 4, count.index)
  availability_zone       = var.azs[count.index]
  map_public_ip_on_launch = true

  tags = merge(local.tags, {
    Name = "${var.project}-public-${var.azs[count.index]}"
    Tier = "public"
  })
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  tags   = merge(local.tags, { Name = "${var.project}-public-rt" })
}

resource "aws_route" "public_default" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "public" {
  count          = local.az_count
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# ---------------------------- Private subnets --------------------------------
resource "aws_subnet" "private" {
  count             = local.az_count
  vpc_id            = aws_vpc.this.id
  cidr_block        = cidrsubnet(var.cidr_block, 4, count.index + 8)
  availability_zone = var.azs[count.index]

  tags = merge(local.tags, {
    Name = "${var.project}-private-${var.azs[count.index]}"
    Tier = "private"
  })
}

# ---------------------------- NAT gateway(s) ---------------------------------
resource "aws_eip" "nat" {
  count  = local.nat_gw_count
  domain = "vpc"
  tags   = merge(local.tags, { Name = "${var.project}-nat-eip-${count.index}" })

  depends_on = [aws_internet_gateway.this]
}

resource "aws_nat_gateway" "this" {
  count         = local.nat_gw_count
  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[count.index].id

  tags = merge(local.tags, { Name = "${var.project}-nat-${count.index}" })

  depends_on = [aws_internet_gateway.this]
}

resource "aws_route_table" "private" {
  count  = local.az_count
  vpc_id = aws_vpc.this.id

  tags = merge(local.tags, {
    Name = "${var.project}-private-rt-${var.azs[count.index]}"
  })
}

resource "aws_route" "private_default" {
  count                  = local.az_count
  route_table_id         = aws_route_table.private[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  # Every private subnet either points at its own NAT (HA) or shares NAT[0]
  nat_gateway_id = var.one_nat_per_az ? aws_nat_gateway.this[count.index].id : aws_nat_gateway.this[0].id
}

resource "aws_route_table_association" "private" {
  count          = local.az_count
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[count.index].id
}
