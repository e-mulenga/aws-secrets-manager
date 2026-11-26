#!/usr/bin/env python3
"""Generate architecture/diagrams/*.png (pip install diagrams; needs graphviz `dot`).

Colour convention:
  blue  = consumed from the AWS Enterprise Landing Zone (read through remote state, never recreated)
  green = created by this repository
  amber = applications and people
"""
import os

from diagrams import Cluster, Diagram, Edge
from diagrams.aws.compute import EC2, Lambda
from diagrams.aws.database import RDS
from diagrams.aws.general import General
from diagrams.aws.integration import Eventbridge, SNS
from diagrams.aws.management import Cloudwatch
from diagrams.aws.network import Endpoint, PrivateSubnet, VPC
from diagrams.aws.security import IAM, SecretsManager
from diagrams.aws.storage import S3
from diagrams.onprem.client import Users

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "architecture", "diagrams")
os.makedirs(OUT, exist_ok=True)
LZ = {"bgcolor": "#E8F0FE", "pencolor": "#1A73E8", "style": "rounded", "fontsize": "13"}
NEW = {"bgcolor": "#E6F4EA", "pencolor": "#188038", "style": "rounded", "fontsize": "13"}
APP = {"bgcolor": "#FFF4E0", "pencolor": "#FF9900", "style": "rounded", "fontsize": "13"}
G = {"fontsize": "20", "pad": "0.5", "nodesep": "0.6", "ranksep": "0.9"}


def d(name, title, direction="LR"):
    return Diagram(title, filename=os.path.join(OUT, name), show=False, direction=direction, graph_attr=G, outformat="png")


with d("executive-architecture", "Secrets management - executive view"):
    app = EC2("Application")
    with Cluster("af-south-1 (this repository)", graph_attr=NEW):
        sm = SecretsManager("Secret\n(rotated every 30 days)")
        rot = Lambda("Rotation Lambda")
        db = RDS("PostgreSQL")
    with Cluster("eu-west-1", graph_attr=NEW):
        rep = SecretsManager("Secret replica")
    app >> Edge(label="GetSecretValue") >> sm
    sm >> Edge(label="invokes") >> rot >> db
    sm >> Edge(label="replicates") >> rep

with d("landing-zone-integration", "Landing Zone integration: consumed vs created", direction="TB"):
    with Cluster("Landing Zone (consumed - never recreated)", graph_attr=LZ):
        state = S3("Remote state\n(contract v2)")
        vpc = VPC("VPC, private subnets,\nDB subnet group")
        topic = SNS("Platform alerts topic")
        keys = General("key_strategy,\nshared_kms_keys.rds")
    with Cluster("This repository", graph_attr=NEW):
        stack = General("Terraform stack")
        sm = SecretsManager("Secret + rotation")
        db = RDS("PostgreSQL")
        fn = Lambda("Rotation Lambda")
    state >> stack
    vpc >> Edge(style="dotted") >> db
    vpc >> Edge(style="dotted") >> fn
    keys - Edge(style="dotted") - stack
    topic << Edge(style="dotted") << stack
    stack >> [sm, db, fn]

with d("rotation-flow", "Rotation: four steps"):
    sm = SecretsManager("Secrets Manager")
    fn = Lambda("Rotation Lambda")
    db = RDS("PostgreSQL")
    sm >> Edge(label="1 createSecret\n(AWSPENDING)") >> fn
    fn >> Edge(label="2 setSecret\nALTER USER") >> db
    fn >> Edge(label="3 testSecret\nnew login") >> db
    fn >> Edge(label="4 finishSecret\n(AWSCURRENT)") >> sm

with d("network-private-access", "Private access without NAT", direction="TB"):
    with Cluster("Landing Zone VPC (af-south-1)", graph_attr=LZ):
        with Cluster("Private subnets", graph_attr=LZ):
            fn = Lambda("Rotation Lambda")
        with Cluster("Database subnets", graph_attr=LZ):
            db = RDS("PostgreSQL")
    with Cluster("Created here", graph_attr=NEW):
        ep = Endpoint("Secrets Manager\ninterface endpoint")
    fn >> Edge(label="5432 (SG to SG)") >> db
    fn >> Edge(label="443") >> ep

with d("replication-dr", "Replication and recovery", direction="TB"):
    with Cluster("af-south-1 (primary)", graph_attr=NEW):
        sm = SecretsManager("Secret")
    with Cluster("eu-west-1 (replica)", graph_attr=NEW):
        rep = SecretsManager("Replica\n(read, promote on failover)")
    sm >> Edge(label="automatic replication") >> rep

with d("iam-trust", "Roles and trust", direction="TB"):
    with Cluster("This repository", graph_attr=NEW):
        lr = IAM("Rotation Lambda role")
        ar = IAM("Application role")
        mr = IAM("RDS monitoring role")
    with Cluster("Trusted services", graph_attr=APP):
        s1 = General("lambda.amazonaws.com")
        s2 = General("ec2.amazonaws.com")
        s3 = General("monitoring.rds.amazonaws.com")
    s1 >> lr
    s2 >> ar
    s3 >> mr

with d("monitoring-and-alerting", "Monitoring and alerting"):
    sm = SecretsManager("Secrets Manager")
    eb = Eventbridge("RotationFailed\nrule")
    fn = Lambda("Rotation Lambda")
    alarm = Cloudwatch("Lambda errors alarm")
    own = SNS("Alerts topic")
    lz = SNS("Landing Zone\nplatform topic")
    people = Users("Operations")
    sm >> eb >> own
    fn >> alarm >> [own, lz]
    own >> people
    lz >> people

with d("threat-model", "Threat model: trust boundaries", direction="TB"):
    with Cluster("Untrusted", graph_attr=APP):
        attacker = Users("Compromised\napplication")
    with Cluster("Controls", graph_attr=NEW):
        iam = IAM("Scoped IAM\n(one secret)")
        sm = SecretsManager("Rotated secret")
        sg = PrivateSubnet("SG-to-SG database access")
    db = RDS("PostgreSQL")
    attacker >> iam >> sm
    attacker >> sg >> db
