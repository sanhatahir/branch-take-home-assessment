"""Reject Terraform plans that mutate infrastructure during initial adoption.

Usage: python scripts/check_terraform_adoption.py PATH_TO_LOCAL_PLAN_JSON
Generate JSON using `terraform show -json adoption.tfplan`; keep it out of Git.
"""
import argparse
import json
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("plan", type=Path)
    args = parser.parse_args()
    plan = json.loads(args.plan.read_text(encoding="utf-8-sig"))
    if plan.get("errored") or plan.get("complete") is False:
        raise SystemExit("Rejected: plan is errored or incomplete")
    resources = plan.get("resource_changes", [])
    mutations = [resource["address"] for resource in resources
                 if resource["change"]["actions"] != ["no-op"]]
    if mutations:
        raise SystemExit("Rejected: non-import changes for " + ", ".join(mutations))
    imports = sum(bool(resource["change"].get("importing")) for resource in resources)
    if not resources:
        raise SystemExit("Rejected: plan has no managed resource changes to review")
    print(f"Adoption check passed: {imports} imports; no resource creates, updates, replacements, or deletes.")


if __name__ == "__main__":
    main()
