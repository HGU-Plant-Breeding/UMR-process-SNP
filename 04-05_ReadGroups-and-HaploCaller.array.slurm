#!/bin/bash
##Name of Job
#SBATCH --job-name=haplo
##maximum run time, can be left out since there is no time limit defined on the cluster
##SBATCH --time=1:00:00
##number of servers used
#SBATCH --nodes=1
##number of allowed tasks per node
#SBATCH --ntasks-per-node=4
##number of cpus used on each server
#SBATCH --cpus-per-task=4
##Allow multiple jobs per node
#SBATCH -s
##amount of mem per cpu
##SBATCH --mem-per-cpu=2G
##Which partition standard, all, gpu or bigmem
#SBATCH --partition=all
##direct job to specific node in partition
##SBATCH -w=default-7
##Array
#SBATCH --array=1-250
##Where to write the log file and how to call it
## %j jobnumber %x name, %a for array
#SBATCH -o ../logs/gatk/%x_%j_%a.log

BASED=/mnt/work_data/max/umr
BAMD=${BASED}/mark_dup/
WD=${BASED}/gatk
SEEDFILE=${BASED}/samples.list
SAMPLE=$(awk "NR==$SLURM_ARRAY_TASK_ID" $SEEDFILE | cut -f 1)
RGPU=H3WGVDSX5
REFD=${BASED}/ref
REF=PN40024.v4.REF

echo "***Loading gatk and samtools***"
source ~/miniconda3/etc/profile.d/conda.sh
conda activate /mnt/tools/gatk

cd ${WD}

echo "***Reference is ${REF}***"
echo "***Sample is ${SAMPLE}***"
echo "***running addreadgroups***"
gatk AddOrReplaceReadGroups -I ${BAMD}/${SAMPLE}_dedup.bam -O ${WD}/${SAMPLE}_dedup_rg.bam -RGLB riesling_umr -RGPL illumina -RGPU ${RGPU} -RGSM ${SAMPLE}
echo exit_status $?

echo "***running samtools index***"
samtools index ${WD}/${SAMPLE}_dedup_rg.bam
echo exit_status $?

echo "***running HaplotypeCaller***"
#gatk CreateSequenceDictionary -R ../ref/PN40024.v4.REF.fasta
#samtools faidx ../ref/PN40024.v4.REF.fasta
gatk HaplotypeCaller --native-pair-hmm-threads 4 -R ${BASED}/ref/${REF}.fasta -I ${WD}/${SAMPLE}_dedup_rg.bam -O ${WD}/${SAMPLE}_dedup_rg.gvcf.gz -ERC GVCF
echo exit_status $?
