# Production Deployment Checklist - Platform Engineer

## Pre-Deployment Verification

### Code Quality & Validation

- [ ] Terraform syntax valid: `terraform validate`
- [ ] Terraform formatting correct: `terraform fmt -recursive`
- [ ] No hardcoded secrets in code
- [ ] All documentation updated
- [ ] Examples work end-to-end
- [ ] GitHub workflows have no syntax errors
- [ ] jq commands in workflow tested locally

### Infrastructure Code Review

**Terraform Templates:**
- [ ] All variables have type and description
- [ ] All outputs have description
- [ ] Resource naming follows conventions (lowercase, hyphens)
- [ ] Tags applied to all resources
- [ ] Backend configuration correct
- [ ] Module sources point to correct paths
- [ ] Variables.tf validation rules present
- [ ] Output sensitivity marked correctly (sensitive passwords)

**GitHub Actions Workflow:**
- [ ] Webhook trigger configuration correct
- [ ] Input parsing handles all sources (Jira, Forms, dispatch)
- [ ] Error handling for parse failures
- [ ] Terraform backend config set correctly
- [ ] Timeout settings reasonable
- [ ] Status reporting configured
- [ ] Secrets properly referenced and escaped

### Security Review

**Secrets & Authentication:**
- [ ] All Azure credentials stored in GitHub secrets
- [ ] GitHub token has minimal required permissions
- [ ] Terraform backend storage account secured
- [ ] No credentials in terraform.tfvars or env files
- [ ] Secrets use GitHub encrypted secrets feature
- [ ] Service principal has least privilege role

**Network Security:**
- [ ] Network Security Group rules reviewed
  - [ ] Only HTTP/HTTPS inbound allowed
  - [ ] Outbound rules appropriate
- [ ] Private endpoints enabled for sensitive services
- [ ] VNet CIDR ranges don't conflict with organization
- [ ] Subnet CIDR ranges appropriately sized
- [ ] NAT Gateway enabled for consistent egress IP (if needed)

**Data Security:**
- [ ] Encryption at rest enabled for storage
- [ ] Encryption in transit enforced (HTTPS)
- [ ] TLS 1.2+ minimum version enforced
- [ ] Storage account "Secure transfer required" enabled
- [ ] Blob public access disabled
- [ ] Key Vault access properly configured (if used)

**Identity & Access:**
- [ ] Managed identities configured on compute resources
- [ ] RBAC roles follow least privilege
- [ ] Container Registry admin credentials rotated
- [ ] No shared account credentials
- [ ] Service principal permissions scoped correctly
- [ ] User-assigned identity tested (if enabled)

**Audit & Compliance:**
- [ ] Logging enabled on all resources
- [ ] Log retention policy defined
- [ ] Diagnostic settings configured
- [ ] Activity logs monitored
- [ ] Cost tracking tags applied
- [ ] Compliance tags applied if required

### Infrastructure Design Review

**Networking:**
- [ ] VNet CIDR and subnet CIDR ranges documented
- [ ] Subnet sizing appropriate for expected growth
- [ ] Service endpoints enabled for Azure services
- [ ] Private Link endpoints configured (if sensitive)
- [ ] NAT Gateway configured (if needed)
- [ ] Route tables configured correctly
- [ ] Network performance acceptable for workload

**Compute Resources:**
- [ ] Compute type (App Service/Container Apps/AKS) appropriate for workload
- [ ] SKU/size appropriate for expected load
- [ ] Auto-scaling configured correctly
- [ ] Replica count appropriate for availability requirements
- [ ] Resource limits set correctly (CPU, memory)
- [ ] VNet integration configured (if applicable)
- [ ] Managed identity assigned

**Storage:**
- [ ] Storage account SKU appropriate (Standard/Premium)
- [ ] Redundancy option matches availability requirements
  - [ ] Dev: LRS (Locally Redundant)
  - [ ] Staging: LRS or GRS
  - [ ] Prod: GRS (Geo-Redundant)
- [ ] Blob retention policy configured
- [ ] Backup strategy defined
- [ ] Blob versioning enabled (if needed)
- [ ] Soft delete enabled

**Container Registry:**
- [ ] Registry SKU matches workload (Standard/Premium)
- [ ] Purge policy configured to clean old images
- [ ] Webhook notifications configured
- [ ] Geo-replication enabled (if multi-region needed)
- [ ] Admin credentials managed securely

**Monitoring & Logging:**
- [ ] Application Insights sampling configured appropriately
- [ ] Log Analytics Workspace created
- [ ] Diagnostic settings enabled on all resources
- [ ] Log retention policy set:
  - [ ] Dev: 30 days (monitoring optional)
  - [ ] Staging: 60 days
  - [ ] Prod: 90 days
- [ ] Alerts configured for:
  - [ ] Application errors/failures
  - [ ] Resource quota warnings
  - [ ] Storage near capacity
  - [ ] High CPU/memory usage
- [ ] Custom metrics/logs configured (if applicable)

### Testing Verification

**Template Testing:**
- [ ] Terraform plan runs without errors
- [ ] Plan output shows expected resources
- [ ] Variable validation works (invalid values rejected)
- [ ] Outputs are generated correctly
- [ ] Destroy plan works cleanly

**Form Integration Testing:**
- [ ] Test deployment via Jira workflow
- [ ] Test deployment via Microsoft Forms
- [ ] Test with all deployment type options
- [ ] Test with all compute type options
- [ ] Verify status updates back to source
- [ ] Verify error handling for invalid inputs

**Azure Verification:**
- [ ] Resources created in correct resource group
- [ ] Resources in correct region
- [ ] Tags applied correctly to all resources
- [ ] Resource naming follows conventions
- [ ] Managed identities have correct permissions
- [ ] Networking configured as expected
- [ ] Storage accounts accessible
- [ ] Container Registry accessible

### Documentation Verification

- [ ] README.md accurately describes system
- [ ] Architecture design matches deployment
- [ ] Troubleshooting guide updated
- [ ] Deployment guide includes new configurations
- [ ] Examples work correctly
- [ ] Jira setup guide accurate
- [ ] Forms setup guide accurate
- [ ] All links in documentation work

### Performance & Scaling

**Compute Scaling:**
- [ ] Auto-scaling rules configured
  - [ ] App Service: Schedule or request-based
  - [ ] Container Apps: Request-based (default)
  - [ ] AKS: Cluster autoscaler enabled
- [ ] Min/max replica counts appropriate
- [ ] Scale-up/down thresholds reasonable
- [ ] Load testing performed (if mission-critical)

**Database Scaling (if applicable):**
- [ ] Connection pooling configured
- [ ] Query performance optimized
- [ ] Indexes present on frequently queried columns
- [ ] Replication strategy defined

### Cost Management

- [ ] Cost estimation reviewed
- [ ] Budget alerts configured
- [ ] Cost anomaly detection enabled
- [ ] Cost optimization settings applied:
  - [ ] Appropriate SKUs for environment
  - [ ] Reserved instances evaluated (Prod)
  - [ ] Spot instances evaluated (if applicable)
- [ ] Cleanup strategy defined for test deployments

## Production Promotion Steps

### Pre-Production Staging

1. **Deploy to Staging:**
   ```bash
   # Submit form/Jira with environment: staging
   ```

2. **Run Smoke Tests:**
   - Verify all endpoints respond
   - Confirm database connectivity
   - Test critical workflows
   - Verify monitoring data flow

3. **Load Testing:**
   - Simulate expected production load
   - Verify auto-scaling triggers
   - Test failover scenarios
   - Document performance metrics

4. **Security Scan:**
   - Run SAST/DAST tools if applicable
   - Verify compliance requirements
   - Penetration test critical paths
   - Validate encryption end-to-end

### Production Promotion

1. **Final Approval:**
   - Sign-off from security team
   - Sign-off from operations team
   - Cost budget approved

2. **Production Deployment:**
   ```bash
   # Submit form/Jira with environment: production
   ```

3. **Post-Deployment Verification:**
   - All resources created
   - Health checks passing
   - Monitoring data flowing
   - Backups running
   - Disaster recovery tested

4. **Communications:**
   - Notify stakeholders of deployment
   - Provide access information
   - Document any manual steps
   - Schedule post-deployment review

## Ongoing Operations

### Daily Checks

- [ ] Application health checks passing
- [ ] No critical alerts in Application Insights
- [ ] Storage not approaching capacity
- [ ] Cost within expected range

### Weekly Checks

- [ ] Log Analytics queries show expected traffic patterns
- [ ] Auto-scaling functioning correctly
- [ ] No failed deployments or updates
- [ ] Backup jobs completed successfully
- [ ] Security findings addressed

### Monthly Checks

- [ ] Access reviews completed
- [ ] Credentials rotated
- [ ] Cost optimization opportunities reviewed
- [ ] Disaster recovery test completed
- [ ] Documentation updated
- [ ] Security patches applied

### Quarterly Reviews

- [ ] Architecture review against requirements
- [ ] Cost optimization review
- [ ] Security audit
- [ ] Capacity planning for future growth
- [ ] Compliance audit

## Incident Response

### Application Down

1. Check GitHub Actions logs for deployment issues
2. Review Application Insights for errors
3. Check Azure Portal for resource health
4. Review Network Security Group rules
5. Verify managed identity permissions
6. Check storage account accessibility

### Performance Degradation

1. Monitor Application Insights for slow requests
2. Check resource utilization (CPU, memory, disk)
3. Review query performance (if applicable)
4. Check network latency
5. Verify auto-scaling is triggering

### Security Incident

1. Review audit logs in Activity Log
2. Check for unauthorized access attempts
3. Verify Network Security Group rules
4. Review access tokens and credentials
5. Implement additional security measures
6. Post-incident review and improvements

## Disaster Recovery

### Backup Strategy

- **Backup Frequency:** Daily
- **Retention:** 30+ days
- **Verification:** Monthly restore test
- **Location:** Geo-redundant storage (GRS)

### Recovery Procedures

```bash
# List available backups
az backup recovery-point list

# Restore from backup
az backup restore

# Test recovery (staging environment)
# 1. Deploy to staging with backup data
# 2. Verify data integrity
# 3. Document recovery time objective (RTO)
```

### Business Continuity

- **RTO (Recovery Time Objective):** < 4 hours
- **RPO (Recovery Point Objective):** < 24 hours
- **Test Frequency:** Quarterly
- **Documentation:** Up-to-date runbooks

## Decommissioning

### Decommission Process

1. **Approval:**
   - Get approval to decommission
   - Document business rationale

2. **Data Archival:**
   - Export all data for compliance
   - Store in secure archive
   - Verify data integrity

3. **Resource Cleanup:**
   ```bash
   terraform destroy
   # Or: az group delete --name {resource-group}
   ```

4. **Access Revocation:**
   - Remove user access
   - Revoke credentials
   - Update documentation

5. **Certification:**
   - Confirm all resources deleted
   - Verify no stray resources
   - Document final state

## Sign-Off

- [ ] Infrastructure Lead: ___________________
- [ ] Security Lead: ___________________
- [ ] Operations Lead: ___________________
- [ ] Date: ___________________

---

**Ready for production?** Complete all checkboxes before proceeding!
